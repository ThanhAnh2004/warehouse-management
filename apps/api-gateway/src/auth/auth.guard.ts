import { CanActivate, ExecutionContext, Inject, Injectable, UnauthorizedException, ServiceUnavailableException } from '@nestjs/common';
import { ClientProxy } from '@nestjs/microservices';
import { firstValueFrom, timeout } from 'rxjs';

@Injectable()
export class AuthGuard implements CanActivate {
  private readonly verifyCache = new Map<string, { data: any; expiresAt: number }>();
  private readonly CACHE_TTL_MS = 5000;

  constructor(
    @Inject('IDENTITY_SERVICE') private readonly identityClient: ClientProxy,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const request = context.switchToHttp().getRequest();
    const authHeader = request.headers.authorization;

    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      throw new UnauthorizedException('Thiếu mã xác thực hoặc phiên đăng nhập không hợp lệ');
    }

    const token = authHeader.split(' ')[1];
    const now = Date.now();
    const cached = this.verifyCache.get(token);
    if (cached && cached.expiresAt > now) {
      request.user = cached.data;
      return true;
    }

    try {
      // Gửi token sang Identity Service để xác thực qua Message Bus (timeout 8s tránh 503 giả khi Atlas Cloud trễ mạng)
      const result = await firstValueFrom(
        this.identityClient.send('auth.verify', { token }).pipe(timeout(8000))
      );

      if (!result || !result.success) {
        this.verifyCache.delete(token);
        throw new UnauthorizedException(result?.message || 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.');
      }

      if (this.verifyCache.size > 200) {
        this.verifyCache.clear();
      }
      this.verifyCache.set(token, { data: result.data, expiresAt: now + this.CACHE_TTL_MS });

      // Gán thông tin user vào request để các controller có thể sử dụng
      request.user = result.data;
      return true;
    } catch (error: any) {
      if (error instanceof UnauthorizedException) {
        throw error;
      }
      // Nếu lỗi mất kết nối microservice hoặc message bus, trả về 503 thay vì 401 để không bị logout nhầm
      throw new ServiceUnavailableException('Hệ thống tạm thời mất kết nối. Đang tự động kết nối lại...');
    }
  }
}
