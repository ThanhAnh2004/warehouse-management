import { Injectable, Logger } from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { Model } from 'mongoose';
import * as nodemailer from 'nodemailer';
import { Alert, AlertDocument } from '../schemas/alert.schema';

@Injectable()
export class NotificationService {
  private readonly logger = new Logger(NotificationService.name);
  private transporter: nodemailer.Transporter;

  constructor(@InjectModel(Alert.name) private alertModel: Model<AlertDocument>) {
    // Sử dụng Ethereal Email cho mục đích test
    this.transporter = nodemailer.createTransport({
      host: 'smtp.ethereal.email',
      port: 587,
      auth: {
        user: 'reva.lang@ethereal.email',
        pass: 'sAteC6VnUjBvV3eUuK'
      }
    });

    // Tạo test account tự động cho chuẩn
    nodemailer.createTestAccount().then(account => {
      this.transporter = nodemailer.createTransport({
        host: account.smtp.host,
        port: account.smtp.port,
        secure: account.smtp.secure,
        auth: {
          user: account.user,
          pass: account.pass,
        },
      });
      this.logger.log(`Ethereal Email initialized. User: ${account.user}`);
    });
  }

  // Ngưỡng mặc định nếu Inventory Service không gửi kèm threshold trong payload
  private readonly DEFAULT_THRESHOLD = 20;
  // Khoảng thời gian (ms) không tạo lại cảnh báo trùng cho cùng 1 sản phẩm (chống spam email)
  private readonly DEDUP_WINDOW_MS = 60 * 60 * 1000; // 1 giờ

  async checkAndCreateAlert(payload: { productId: string, productName: string, newStock: number, threshold?: number, alertType?: string }) {
    const threshold = payload.threshold ?? this.DEFAULT_THRESHOLD;
    const alertType = payload.alertType === 'OVERSTOCK' ? 'OVERSTOCK' : 'LOW_STOCK';
    const isLow = alertType === 'LOW_STOCK';
    this.logger.log(`Received stock change for ${payload.productName}: type=${alertType}, stock=${payload.newStock}, threshold=${threshold}`);

    // Tự động xóa cảnh báo cũ nếu tồn kho đã trở lại ngưỡng an toàn (vd: vừa nhập bổ sung PO)
    if (isLow && payload.newStock >= threshold) {
      const removed = await this.alertModel.deleteMany({
        productId: payload.productId,
        alertType: 'LOW_STOCK',
      }).exec();
      if (removed.deletedCount > 0) {
        this.logger.log(`Auto-resolved ${removed.deletedCount} LOW_STOCK alert(s) for ${payload.productName} (stock=${payload.newStock} >= ${threshold}).`);
      }
      return;
    }
    if (!isLow && payload.newStock <= threshold) {
      await this.alertModel.deleteMany({
        productId: payload.productId,
        alertType: 'OVERSTOCK',
      }).exec();
      return;
    }

    const message = isLow
      ? `Sản phẩm ${payload.productName} đã giảm xuống dưới mức tồn kho tối thiểu (Hiện tại: ${payload.newStock} / Tối thiểu: ${threshold}).`
      : `Sản phẩm ${payload.productName} đã vượt quá mức tồn kho tối đa (Hiện tại: ${payload.newStock} / Tối đa: ${threshold}).`;

    // Upsert cảnh báo cho (productId, alertType) để tránh trùng lặp và luôn cập nhật số tồn mới nhất
    const existingList = await this.alertModel
      .find({ productId: payload.productId, alertType })
      .sort({ updatedAt: -1, createdAt: -1 })
      .exec();

    if (existingList.length > 0) {
      const existing = existingList[0];
      if (existingList.length > 1) {
        const dupIds = existingList.slice(1).map((d) => d._id);
        await this.alertModel.deleteMany({ _id: { $in: dupIds } }).exec();
      }
      const droppedLower = isLow && payload.newStock < (existing.currentStock ?? payload.newStock);
      const lastUpdatedMs = new Date((existing as any).updatedAt || (existing as any).createdAt || 0).getTime();
      const outsideDedupWindow = Date.now() - lastUpdatedMs >= this.DEDUP_WINDOW_MS;

      existing.productName = payload.productName;
      existing.currentStock = payload.newStock;
      existing.threshold = threshold;
      existing.message = message;
      if (droppedLower) {
        existing.isRead = false;
      }
      await existing.save();

      if (droppedLower && outsideDedupWindow) {
        await this.sendStockAlertEmail(alertType, payload.productName, payload.newStock, threshold);
      } else {
        this.logger.log(`Updated existing ${alertType} alert for ${payload.productName} (stock=${payload.newStock}, threshold=${threshold}).`);
      }
      return;
    }

    this.logger.warn(`${alertType} for ${payload.productName} (stock=${payload.newStock}, threshold=${threshold})! Creating alert.`);
    const newAlert = new this.alertModel({
      productId: payload.productId,
      productName: payload.productName,
      alertType,
      currentStock: payload.newStock,
      threshold,
      message,
      isRead: false,
    });
    await newAlert.save();
    await this.sendStockAlertEmail(alertType, payload.productName, payload.newStock, threshold);
  }

  async sendStockAlertEmail(alertType: string, productName: string, currentQuantity: number, threshold?: number) {
    const isLow = alertType !== 'OVERSTOCK';
    const thresholdText = threshold !== undefined ? ` (Ngưỡng: ${threshold})` : '';
    const subject = isLow ? '🚨 CẢNH BÁO THIẾU TỒN KHO' : '📦 CẢNH BÁO VƯỢT TỒN KHO';
    const headline = isLow
      ? `Sản phẩm: ${productName} hiện tại đang thiếu tồn kho nghiêm trọng.`
      : `Sản phẩm: ${productName} đã vượt quá số lượng tồn kho cho phép.`;
    const action = isLow ? 'Vui lòng tiến hành nhập thêm hàng ngay lập tức!' : 'Cần xem xét chương trình xả hàng hoặc ngưng nhập thêm.';
    const color = isLow ? 'red' : '#d97706';

    const mailOptions = {
      from: '"Hệ thống Quản lý Kho" <alert@warehouse.local>',
      to: 'manager@gmail.com',
      subject,
      text: `${headline}\nSố lượng hiện tại: ${currentQuantity}${thresholdText}.\n${action}`,
      html: `<h3>${subject}</h3>
             <p>${headline}</p>
             <p>Số lượng hiện tại: <b style="color:${color}">${currentQuantity}</b>${thresholdText}</p>
             <p><b>${action}</b></p>`
    };

    try {
      const info = await this.transporter.sendMail(mailOptions);
      this.logger.log(`${alertType} email alert sent! Preview URL: ${nodemailer.getTestMessageUrl(info)}`);
    } catch (error) {
      this.logger.error('Error sending email', error);
    }
  }

  async getAlerts() {
    return this.alertModel.find().sort({ isRead: 1, updatedAt: -1, createdAt: -1 }).limit(100).exec();
  }

  async syncLiveLowStock(lowStockItems: any[] = []) {
    const activeIds = new Set(
      lowStockItems.map((it) => it.productId).filter(Boolean),
    );

    // 1. Remove stale LOW_STOCK alerts whose product was restocked above threshold or deleted
    await this.alertModel
      .deleteMany({
        alertType: 'LOW_STOCK',
        productId: { $nin: Array.from(activeIds) },
      })
      .exec();

    // 2. Upsert live alerts for every active low-stock product
    for (const item of lowStockItems) {
      if (!item?.productId) continue;
      const currentQty = Number(item.currentQuantity ?? item.newStock ?? 0);
      const threshold = Number(item.minStockLevel ?? item.threshold ?? 10);
      const productName = item.name || item.productName || item.sku || item.productId;
      const message = `Sản phẩm ${productName} đã giảm xuống dưới mức tồn kho tối thiểu (Hiện tại: ${currentQty} / Tối thiểu: ${threshold}).`;

      const existingList = await this.alertModel
        .find({ productId: item.productId, alertType: 'LOW_STOCK' })
        .sort({ updatedAt: -1, createdAt: -1 })
        .exec();

      if (existingList.length > 0) {
        const existing = existingList[0];
        if (existingList.length > 1) {
          const dupIds = existingList.slice(1).map((d) => d._id);
          await this.alertModel.deleteMany({ _id: { $in: dupIds } }).exec();
        }
        const droppedLower = currentQty < (existing.currentStock ?? currentQty);
        existing.productName = productName;
        existing.currentStock = currentQty;
        existing.threshold = threshold;
        existing.message = message;
        if (droppedLower) existing.isRead = false;
        await existing.save();
      } else {
        await new this.alertModel({
          productId: item.productId,
          productName,
          alertType: 'LOW_STOCK',
          currentStock: currentQty,
          threshold,
          message,
          isRead: false,
        }).save();
      }
    }

    return this.getAlerts();
  }

  async markAsRead(id: string) {
    return this.alertModel.findByIdAndUpdate(id, { isRead: true }, { new: true }).exec();
  }

  async deleteAlert(id: string) {
    return this.alertModel.findByIdAndDelete(id).exec();
  }
}
