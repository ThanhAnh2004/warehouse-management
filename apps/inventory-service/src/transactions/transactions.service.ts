import { Injectable, Inject, Logger, OnModuleInit } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository, DataSource, EntityManager } from 'typeorm';
import { Transaction, TransactionStatus, TransactionType } from './entities/transaction.entity';
import { SagaInstance, SagaStatus, SagaType } from './entities/saga-instance.entity';
import { Inventory } from '../stock/entities/inventory.entity';
import { Product } from '../products/entities/product.entity';
import { Location } from '../stock/entities/location.entity';
import { CreateTransactionDto } from './dto/create-transaction.dto';
import { ClientProxy, RpcException } from '@nestjs/microservices';
import { firstValueFrom } from 'rxjs';

const DEFAULT_WAREHOUSE = 'A1-L1';

export interface CreateTransactionOptions {
  releaseReservedQuantity?: number;
  unitPrice?: number;
  skipStockMutation?: boolean;
  skipAlert?: boolean;
  manager?: EntityManager;
}

@Injectable()
export class TransactionsService implements OnModuleInit {
  private readonly logger = new Logger(TransactionsService.name);

  constructor(
    private readonly dataSource: DataSource,
    @InjectRepository(Transaction)
    private readonly transactionRepository: Repository<Transaction>,
    @InjectRepository(SagaInstance)
    private readonly sagaRepository: Repository<SagaInstance>,
    @InjectRepository(Inventory)
    private readonly inventoryRepository: Repository<Inventory>,
    @InjectRepository(Product)
    private readonly productRepository: Repository<Product>,
    @InjectRepository(Location)
    private readonly locationRepository: Repository<Location>,
    @Inject('NOTIFICATION_SERVICE') private readonly notificationClient: ClientProxy,
  ) {}

  async onModuleInit() {
    await this.backfillProductSnapshots();
  }

  private async backfillProductSnapshots() {
    try {
      const updated = await this.dataSource.query(`
        UPDATE transactions t
        SET "productName" = p.name,
            "productSku" = p.sku,
            "productUnit" = COALESCE(p.unit, 'Chiếc'),
            "unitPrice" = COALESCE(p.price, 0)
        FROM products p
        WHERE t."productId" = p.id::text
          AND t."productName" IS NULL
      `);
      if (updated?.[1] > 0) {
        this.logger.log(`Đã bổ sung snapshot sản phẩm cho ${updated[1]} bản ghi lịch sử giao dịch.`);
      }
    } catch (e: any) {
      this.logger.warn(`Không thể backfill snapshot giao dịch: ${e?.message}`);
    }
  }

  /**
   * Tạo giao dịch kho với bảo đảm toàn vẹn dữ liệu ACID trong cùng 1 Database context.
   * Không còn cần Saga bù trừ phân tán - nếu có bất kỳ lỗi nào, DB tự động ROLLBACK.
   */
  async create(
    createTransactionDto: CreateTransactionDto,
    options?: CreateTransactionOptions,
  ): Promise<Transaction> {
    this.validateBusinessRules(createTransactionDto);

    const runInTransaction = async (manager: EntityManager) => {
      const { type, productId, quantity, locationFrom, locationTo, createdBy, note } = createTransactionDto;

      // 1. Kiểm tra sản phẩm tồn tại
      const product = await manager.findOne(Product, { where: { id: productId } });
      if (!product) {
        throw new RpcException(`Sản phẩm với ID [${productId}] không tồn tại.`);
      }

      const typeLabels: Record<string, string> = {
        INBOUND: 'Nhập kho',
        OUTBOUND: 'Xuất kho',
        TRANSFER: 'Điều chuyển kệ',
        ADJUSTMENT: 'Kiểm kê / Điều chỉnh',
      };
      const formatLoc = (loc?: string) =>
        !loc || loc === 'DEFAULT_WAREHOUSE' ? 'Hàng chờ phân kệ' : `Kệ ${loc}`;

      const nowStr = new Date().toISOString();
      const stepLogs = [
        {
          step: 'INITIAL',
          action: `Bắt đầu xử lý giao dịch ${typeLabels[type] || type} cho sản phẩm ${product.name} (SKU: ${product.sku})`,
          status: 'SUCCESS' as const,
          timestamp: nowStr,
        },
      ];

      // 2. Cập nhật tồn kho theo từng loại giao dịch (bỏ qua nếu nghiệp vụ gọi đã mutate nguyên khối trước đó)
      let targetLocationForAlert: string | null = null;
      let newStockForAlert: number = 0;

      if (options?.skipStockMutation) {
        stepLogs.push({
          step: 'STOCK_PUTAWAY_ACID',
          action: `Phân bổ ${quantity} sản phẩm từ ${formatLoc(locationFrom)} vào ${formatLoc(locationTo || DEFAULT_WAREHOUSE)} thành công.`,
          status: 'SUCCESS',
          timestamp: new Date().toISOString(),
        });
      } else {
        switch (type) {
        case TransactionType.INBOUND: {
          const locCode = locationTo || DEFAULT_WAREHOUSE;
          targetLocationForAlert = locCode;
          const locEntity = await manager.findOne(Location, { where: { code: locCode } });

          let inv = await manager.findOne(Inventory, { where: { productId, location: locCode } });
          if (!inv) {
            inv = manager.create(Inventory, {
              productId,
              location: locCode,
              locationId: locEntity?.id,
              currentQuantity: quantity,
              reservedQuantity: 0,
              createdBy: createdBy || 'Quản trị viên',
            });
          } else {
            inv.currentQuantity += quantity;
          }
          await manager.save(Inventory, inv);
          newStockForAlert = inv.currentQuantity;

          stepLogs.push({
            step: 'STOCK_INCREMENT_ACID',
            action: `Nhập +${quantity} vào ${formatLoc(locCode)}. Tồn kho mới: ${inv.currentQuantity}`,
            status: 'SUCCESS',
            timestamp: new Date().toISOString(),
          });
          break;
        }

        case TransactionType.OUTBOUND: {
          const locCode = locationFrom || DEFAULT_WAREHOUSE;
          targetLocationForAlert = locCode;

          const inv = await manager.findOne(Inventory, { where: { productId, location: locCode } });
          if (!inv || inv.currentQuantity < quantity) {
            const available = inv ? inv.currentQuantity : 0;
            throw new RpcException(
              `Tồn kho không đủ để xuất! Kệ [${locCode}] hiện có ${available} sản phẩm, yêu cầu xuất: ${quantity}.`
            );
          }

          inv.currentQuantity -= quantity;
          if (options?.releaseReservedQuantity) {
            inv.reservedQuantity = Math.max(
              0,
              (inv.reservedQuantity || 0) - options.releaseReservedQuantity,
            );
          }
          await manager.save(Inventory, inv);
          newStockForAlert = inv.currentQuantity;

          stepLogs.push({
            step: 'STOCK_DECREMENT_ACID',
            action: `Xuất -${quantity} từ Kệ [${locCode}]. Tồn kho còn lại: ${inv.currentQuantity}`,
            status: 'SUCCESS',
            timestamp: new Date().toISOString(),
          });
          break;
        }

        case TransactionType.TRANSFER: {
          const fromLoc = locationFrom!;
          const toLoc = locationTo!;

          // Trừ kệ nguồn
          const invFrom = await manager.findOne(Inventory, { where: { productId, location: fromLoc } });
          if (!invFrom || invFrom.currentQuantity < quantity) {
            const available = invFrom ? invFrom.currentQuantity : 0;
            throw new RpcException(
              `Kệ nguồn [${fromLoc}] không đủ hàng để chuyển! Hiện có: ${available}, yêu cầu: ${quantity}.`
            );
          }
          invFrom.currentQuantity -= quantity;
          await manager.save(Inventory, invFrom);

          // Cộng kệ đích
          const toLocEntity = await manager.findOne(Location, { where: { code: toLoc } });
          let invTo = await manager.findOne(Inventory, { where: { productId, location: toLoc } });
          if (!invTo) {
            invTo = manager.create(Inventory, {
              productId,
              location: toLoc,
              locationId: toLocEntity?.id,
              currentQuantity: quantity,
              reservedQuantity: 0,
              createdBy: createdBy || 'system',
            });
          } else {
            invTo.currentQuantity += quantity;
          }
          await manager.save(Inventory, invTo);
          newStockForAlert = invFrom.currentQuantity;

          stepLogs.push({
            step: 'STOCK_RELOCATION_ACID',
            action: `Điều chuyển ${quantity} từ [${fromLoc}] sang [${toLoc}] thành công.`,
            status: 'SUCCESS',
            timestamp: new Date().toISOString(),
          });
          break;
        }

        case TransactionType.ADJUSTMENT: {
          const locCode = locationTo || locationFrom || 'DEFAULT_WAREHOUSE';
          targetLocationForAlert = locCode;
          const locEntity = await manager.findOne(Location, { where: { code: locCode } });

          let inv = await manager.findOne(Inventory, { where: { productId, location: locCode } });
          if (!inv) {
            if (quantity < 0) {
              throw new RpcException(
                `Không thể kiểm kê giảm tồn tại ${formatLoc(locCode)} vì vị trí này chưa có hàng tồn.`,
              );
            }
            inv = manager.create(Inventory, {
              productId,
              location: locCode,
              locationId: locEntity?.id,
              currentQuantity: quantity,
              reservedQuantity: 0,
              createdBy: createdBy || 'Quản trị viên',
            });
          } else {
            const reserved = inv.reservedQuantity || 0;
            const available = Math.max(0, inv.currentQuantity - reserved);
            if (quantity < 0) {
              const deduct = Math.abs(quantity);
              if (deduct > available) {
                throw new RpcException(
                  reserved > 0
                    ? `Không đủ tồn kho khả dụng tại ${formatLoc(locCode)} (Tổng tồn: ${inv.currentQuantity}, đang giữ chỗ đơn hàng: ${reserved}, khả dụng: ${available}, yêu cầu giảm: ${deduct}).`
                    : `Tồn kho tại ${formatLoc(locCode)} không đủ để giảm (Hiện tại: ${inv.currentQuantity}, yêu cầu giảm: ${deduct}).`,
                );
              }
            }
            inv.currentQuantity += quantity;
            if (locEntity && !inv.locationId) {
              inv.locationId = locEntity.id;
            }
          }
          await manager.save(Inventory, inv);
          newStockForAlert = inv.currentQuantity;

          stepLogs.push({
            step: 'STOCK_ADJUSTMENT_ACID',
            action: `Kiểm kê điều chỉnh ${quantity > 0 ? '+' + quantity : quantity} tại ${formatLoc(locCode)}. Tồn kho mới: ${inv.currentQuantity}`,
            status: 'SUCCESS',
            timestamp: new Date().toISOString(),
          });
          break;
        }

        default:
          throw new RpcException(`Loại giao dịch không hỗ trợ: ${type}`);
        }
      }

      // 3. Tạo bản ghi lịch sử tiến trình để theo dõi trên giao diện
      stepLogs.push({
        step: 'COMPLETED',
        action: `Giao dịch hoàn tất thành công và đã được ghi nhận vào sổ kho.`,
        status: 'SUCCESS',
        timestamp: new Date().toISOString(),
      });

      const saga = manager.create(SagaInstance, {
        transactionId: 'pending',
        sagaType: type as unknown as SagaType,
        status: SagaStatus.COMPLETED,
        currentStep: 'COMPLETED',
        payload: createTransactionDto,
        stepLogs,
      });
      const savedSaga = await manager.save(SagaInstance, saga);

      // 4. Ghi nhận Transaction kèm snapshot sản phẩm
      const resolvedUnitPrice =
        options?.unitPrice !== undefined ? Number(options.unitPrice) : Number(product.price || 0);
      const tx = manager.create(Transaction, {
        ...createTransactionDto,
        productName: product.name,
        productSku: product.sku,
        productUnit: product.unit || 'Chiếc',
        unitPrice: resolvedUnitPrice,
        status: TransactionStatus.COMPLETED,
        sagaId: savedSaga.id,
      });
      const savedTx = await manager.save(Transaction, tx);

      // Cập nhật lại transactionId trong saga_instance
      savedSaga.transactionId = savedTx.id;
      await manager.save(SagaInstance, savedSaga);

      this.logger.log(`[ACID Transaction] ${type} for Product ${product.name} (Qty: ${quantity}) committed successfully. Tx ID: ${savedTx.id}`);

      // 5. Tính tổng tồn kho toàn kho (cộng tất cả các kệ) và kích hoạt sự kiện cảnh báo
      //    Bỏ qua TRANSFER vì chuyển kệ nội bộ không làm thay đổi tổng tồn toàn kho.
      let totalStockAfterMutation: number | null = null;
      if (!options?.skipStockMutation && !options?.skipAlert && type !== TransactionType.TRANSFER) {
        const allProductInvs = await manager.find(Inventory, { where: { productId } });
        totalStockAfterMutation = allProductInvs.reduce(
          (sum, row) => sum + (row.currentQuantity || 0),
          0,
        );
      }

      return { savedTx, product, totalStockAfterMutation };
    };

    const result = options?.manager
      ? await runInTransaction(options.manager)
      : await this.dataSource.transaction(runInTransaction);

    if (result.totalStockAfterMutation !== null) {
      this.checkAndEmitAlert(result.product, result.totalStockAfterMutation);
    }

    return result.savedTx;
  }

  private async checkAndEmitAlert(product: Product, currentStock: number) {
    try {
      const minStock = product.minStockLevel ?? 10;
      firstValueFrom(
        this.notificationClient.emit('product.stock.changed', {
          productId: product.id,
          productName: product.name,
          newStock: currentStock,
          threshold: minStock,
          alertType: 'LOW_STOCK',
        }),
      ).catch(() => {});
    } catch (e: any) {
      this.logger.warn(`Failed to emit notification alert: ${e.message}`);
    }
  }

  private validateBusinessRules(dto: CreateTransactionDto) {
    const { type, quantity, locationFrom, locationTo } = dto;

    if (type === TransactionType.ADJUSTMENT) {
      if (!quantity) {
        throw new RpcException('ADJUSTMENT yêu cầu quantity khác 0 (dương: tăng, âm: giảm tồn kho)');
      }
      if (!locationFrom && !locationTo) {
        throw new RpcException('ADJUSTMENT yêu cầu locationFrom hoặc locationTo');
      }
      return;
    }

    if (!quantity || quantity <= 0) {
      throw new RpcException('quantity phải là số dương với INBOUND/OUTBOUND/TRANSFER');
    }
    if (type === TransactionType.INBOUND && !dto.locationTo) {
      dto.locationTo = DEFAULT_WAREHOUSE;
    }
    if (type === TransactionType.OUTBOUND && !locationFrom) {
      throw new RpcException('OUTBOUND yêu cầu Từ Kệ Kho (locationFrom)');
    }
    if (type === TransactionType.TRANSFER && (!locationFrom || !locationTo)) {
      throw new RpcException('TRANSFER yêu cầu cả locationFrom và locationTo');
    }
  }

  async findAll(
    payloadOrPage: any = {},
    limitParam?: number,
  ): Promise<{ data: Transaction[]; total: number; page: number; limit: number }> {
    const isNumberCall = typeof payloadOrPage === 'number';
    const page = isNumberCall ? payloadOrPage : (payloadOrPage?.page || 1);
    const limit = isNumberCall ? (limitParam || 20) : (payloadOrPage?.limit || 20);

    const payload = isNumberCall ? {} : (payloadOrPage || {});
    const sortBy = payload.sortBy || 'createdAt';
    const sortOrder = payload.sortOrder || 'DESC';

    const queryBuilder = this.transactionRepository.createQueryBuilder('tx');

    if (payload.type) {
      queryBuilder.andWhere('tx.type = :type', { type: payload.type });
    }

    if (payload.status) {
      queryBuilder.andWhere('tx.status = :status', { status: payload.status });
    }

    if ((payload as any).startDate) {
      queryBuilder.andWhere('tx.createdAt >= :startDate', { startDate: new Date((payload as any).startDate) });
    }

    if ((payload as any).endDate) {
      const end = new Date((payload as any).endDate);
      end.setHours(23, 59, 59, 999);
      queryBuilder.andWhere('tx.createdAt <= :endDate', { endDate: end });
    }

    if (payload.search) {
      const rawSearch = payload.search.trim();
      const s = `%${rawSearch}%`;
      // Hỗ trợ tìm theo mã giao dịch rút gọn dạng NK-261127-F8DD05 hoặc 6-8 ký tự đầu UUID
      const shortCodeMatch = rawSearch.match(/^(?:NK|XK|DC|KK|GD)-(?:\d{6}-)?([0-9a-fA-F]{4,8})$/i);
      const idSearch = shortCodeMatch ? `${shortCodeMatch[1]}%` : s;
      const searchProductIds = (payload as any).productIds || [];
      if (Array.isArray(searchProductIds) && searchProductIds.length > 0) {
        queryBuilder.andWhere(
          '(tx.note ILIKE :s OR tx.productName ILIKE :s OR tx.productSku ILIKE :s OR tx.createdBy ILIKE :s OR CAST(tx.id AS text) ILIKE :idSearch OR CAST(tx.type AS text) ILIKE :s OR CAST(tx.status AS text) ILIKE :s OR tx.productId IN (:...searchProductIds))',
          { s, idSearch, searchProductIds }
        );
      } else {
        queryBuilder.andWhere(
          '(tx.note ILIKE :s OR tx.productName ILIKE :s OR tx.productSku ILIKE :s OR tx.createdBy ILIKE :s OR CAST(tx.id AS text) ILIKE :idSearch OR CAST(tx.type AS text) ILIKE :s OR CAST(tx.status AS text) ILIKE :s OR tx.productId ILIKE :s)',
          { s, idSearch }
        );
      }
    }

    const allowedSortFields = ['createdAt', 'quantity', 'type', 'status', 'updatedAt'];
    const sortField = allowedSortFields.includes(sortBy) ? `tx.${sortBy}` : 'tx.createdAt';

    queryBuilder
      .orderBy(sortField, sortOrder.toUpperCase() === 'ASC' ? 'ASC' : 'DESC')
      .skip((page - 1) * limit)
      .take(limit);

    const [data, total] = await queryBuilder.getManyAndCount();
    return { data, total, page, limit };
  }

  async findByProduct(
    productId: string,
    page: number = 1,
    limit: number = 20,
  ): Promise<{ data: Transaction[]; total: number; page: number; limit: number }> {
    const [data, total] = await this.transactionRepository.findAndCount({
      where: { productId },
      order: { createdAt: 'DESC' },
      skip: (page - 1) * limit,
      take: limit,
    });
    return { data, total, page, limit };
  }

  async findOne(id: string): Promise<Transaction | null> {
    return this.transactionRepository.findOne({ where: { id } });
  }

  async update(id: string, dto: { quantity?: number; note?: string }): Promise<Transaction> {
    const result = await this.dataSource.transaction(async (manager) => {
      const tx = await manager.findOne(Transaction, { where: { id } });
      if (!tx) throw new RpcException('Không tìm thấy giao dịch.');

      let alertProduct: Product | null = null;
      let totalStockAfter: number | null = null;

      if (
        tx.type === TransactionType.ADJUSTMENT &&
        dto.quantity !== undefined &&
        Number(dto.quantity) !== tx.quantity
      ) {
        const newQty = Number(dto.quantity);
        if (!Number.isFinite(newQty) || newQty === 0) {
          throw new RpcException('Số lượng điều chỉnh kiểm kê phải khác 0.');
        }
        const delta = newQty - tx.quantity;
        const locCode = tx.locationTo || tx.locationFrom || 'DEFAULT_WAREHOUSE';
        const locLabel = locCode === 'DEFAULT_WAREHOUSE' ? 'Hàng chờ phân kệ' : `Kệ ${locCode}`;
        const locEntity = await manager.findOne(Location, { where: { code: locCode } });

        let inv = await manager.findOne(Inventory, { where: { productId: tx.productId, location: locCode } });
        if (!inv) {
          if (delta < 0) {
            throw new RpcException(`Không đủ tồn kho khả dụng tại ${locLabel} để cập nhật giảm thêm ${Math.abs(delta)}.`);
          }
          inv = manager.create(Inventory, {
            productId: tx.productId,
            location: locCode,
            locationId: locEntity?.id,
            currentQuantity: delta,
            reservedQuantity: 0,
            createdBy: tx.createdBy || 'Quản trị viên',
          });
        } else {
          const reserved = inv.reservedQuantity || 0;
          const available = Math.max(0, inv.currentQuantity - reserved);
          if (delta < 0 && Math.abs(delta) > available) {
            throw new RpcException(
              reserved > 0
                ? `Không đủ tồn kho khả dụng tại ${locLabel} để giảm thêm ${Math.abs(delta)} (Tổng tồn: ${inv.currentQuantity}, đang giữ chỗ: ${reserved}, khả dụng: ${available}).`
                : `Tồn kho tại ${locLabel} không đủ để giảm thêm ${Math.abs(delta)} (Hiện tại: ${inv.currentQuantity}).`,
            );
          }
          inv.currentQuantity += delta;
        }
        await manager.save(Inventory, inv);
        tx.quantity = newQty;

        alertProduct = await manager.findOne(Product, { where: { id: tx.productId } });
        const allInvs = await manager.find(Inventory, { where: { productId: tx.productId } });
        totalStockAfter = allInvs.reduce((sum, row) => sum + (row.currentQuantity || 0), 0);
      }

      if (dto.note !== undefined) {
        tx.note = dto.note;
      }

      const saved = await manager.save(Transaction, tx);
      return { saved, alertProduct, totalStockAfter };
    });

    if (result.alertProduct && result.totalStockAfter !== null) {
      this.checkAndEmitAlert(result.alertProduct, result.totalStockAfter);
    }

    return result.saved;
  }

  async delete(id: string): Promise<{ success: boolean; message: string }> {
    const result = await this.dataSource.transaction(async (manager) => {
      const tx = await manager.findOne(Transaction, { where: { id } });
      if (!tx) throw new RpcException('Không tìm thấy giao dịch.');

      let alertProduct: Product | null = null;
      let totalStockAfter: number | null = null;

      if (tx.type === TransactionType.ADJUSTMENT && tx.quantity !== 0) {
        const revertDelta = -tx.quantity;
        const locCode = tx.locationTo || tx.locationFrom || 'DEFAULT_WAREHOUSE';
        const locLabel = locCode === 'DEFAULT_WAREHOUSE' ? 'Hàng chờ phân kệ' : `Kệ ${locCode}`;
        const locEntity = await manager.findOne(Location, { where: { code: locCode } });

        let inv = await manager.findOne(Inventory, { where: { productId: tx.productId, location: locCode } });
        if (!inv) {
          if (revertDelta > 0) {
            inv = manager.create(Inventory, {
              productId: tx.productId,
              location: locCode,
              locationId: locEntity?.id,
              currentQuantity: revertDelta,
              reservedQuantity: 0,
              createdBy: tx.createdBy || 'Quản trị viên',
            });
            await manager.save(Inventory, inv);
          }
        } else {
          const reserved = inv.reservedQuantity || 0;
          const available = Math.max(0, inv.currentQuantity - reserved);
          if (revertDelta < 0 && Math.abs(revertDelta) > available) {
            throw new RpcException(
              reserved > 0
                ? `Không thể hoàn tác phiếu tăng tồn tại ${locLabel} vì cần trừ ${Math.abs(revertDelta)} nhưng chỉ còn ${available} khả dụng (đang giữ chỗ: ${reserved}).`
                : `Không thể hoàn tác phiếu tăng tồn tại ${locLabel} vì tồn hiện tại (${inv.currentQuantity}) nhỏ hơn số lượng cần hoàn tác (${Math.abs(revertDelta)}).`,
            );
          }
          inv.currentQuantity += revertDelta;
          await manager.save(Inventory, inv);
        }

        alertProduct = await manager.findOne(Product, { where: { id: tx.productId } });
        const allInvs = await manager.find(Inventory, { where: { productId: tx.productId } });
        totalStockAfter = allInvs.reduce((sum, row) => sum + (row.currentQuantity || 0), 0);
      }

      await manager.remove(Transaction, tx);
      return { alertProduct, totalStockAfter };
    });

    if (result.alertProduct && result.totalStockAfter !== null) {
      this.checkAndEmitAlert(result.alertProduct, result.totalStockAfter);
    }

    return { success: true, message: 'Đã xóa giao dịch thành công.' };
  }

  // --- Truy vấn nhật ký tiến trình xử lý giao dịch ---
  async getSagaByTransactionId(transactionId: string) {
    const saga = await this.sagaRepository.findOne({ where: { transactionId } });
    if (!saga) {
      // Nếu là giao dịch cũ chưa có bản ghi tiến trình, dựng lại nhật ký hoàn tất chuẩn
      const tx = await this.transactionRepository.findOne({ where: { id: transactionId } });
      if (!tx) return null;
      const typeLabels: Record<string, string> = {
        INBOUND: 'Nhập kho',
        OUTBOUND: 'Xuất kho',
        TRANSFER: 'Điều chuyển kệ',
        ADJUSTMENT: 'Kiểm kê / Điều chỉnh',
      };
      if (tx.status === TransactionStatus.FAILED) {
        return {
          id: `tx-${tx.id.slice(0, 8)}`,
          transactionId: tx.id,
          sagaType: tx.type,
          status: 'FAILED',
          currentStep: 'FAILED',
          errorMessage: tx.note || 'Giao dịch không hoàn tất và đã bị hủy hoặc hoàn tác.',
          payload: { productId: tx.productId, type: tx.type, quantity: tx.quantity },
          stepLogs: [
            { step: 'INITIAL', action: `Bắt đầu xử lý giao dịch ${typeLabels[tx.type] || tx.type}`, status: 'SUCCESS', timestamp: tx.createdAt.toISOString() },
            { step: 'FAILED', action: `Giao dịch thất bại — tồn kho không bị sai lệch.`, status: 'FAILED', error: tx.note || 'Xử lý giao dịch không thành công.', timestamp: tx.updatedAt.toISOString() },
          ],
          createdAt: tx.createdAt,
        };
      }
      if (tx.status === TransactionStatus.PENDING) {
        return {
          id: `tx-${tx.id.slice(0, 8)}`,
          transactionId: tx.id,
          sagaType: tx.type,
          status: 'IN_PROGRESS',
          currentStep: 'INITIAL',
          payload: { productId: tx.productId, type: tx.type, quantity: tx.quantity },
          stepLogs: [
            { step: 'INITIAL', action: `Khởi tạo giao dịch ${typeLabels[tx.type] || tx.type} — đang chờ hoàn tất.`, status: 'SUCCESS', timestamp: tx.createdAt.toISOString() },
          ],
          createdAt: tx.createdAt,
        };
      }
      return {
        id: `tx-${tx.id.slice(0, 8)}`,
        transactionId: tx.id,
        sagaType: tx.type,
        status: 'COMPLETED',
        currentStep: 'COMPLETED',
        payload: { productId: tx.productId, type: tx.type, quantity: tx.quantity },
        stepLogs: [
          { step: 'INITIAL', action: `Bắt đầu xử lý giao dịch ${typeLabels[tx.type] || tx.type}`, status: 'SUCCESS', timestamp: tx.createdAt.toISOString() },
          { step: 'ACID_EXECUTION', action: `Thực thi cập nhật tồn kho và ghi nhận vào sổ cái giao dịch`, status: 'SUCCESS', timestamp: tx.createdAt.toISOString() },
          { step: 'COMPLETED', action: `Giao dịch hoàn tất thành công và đồng bộ tồn kho`, status: 'SUCCESS', timestamp: tx.updatedAt.toISOString() },
        ],
        createdAt: tx.createdAt,
      };
    }
    return saga;
  }

  async getSagaById(id: string) {
    return this.sagaRepository.findOne({ where: { id } });
  }

  async getAllSagas(page = 1, limit = 20, status?: string) {
    const where: any = {};
    if (status) where.status = status;
    const [data, total] = await this.sagaRepository.findAndCount({
      where,
      order: { createdAt: 'DESC' },
      skip: (page - 1) * limit,
      take: limit,
    });
    return { data, total, page, limit };
  }
}
