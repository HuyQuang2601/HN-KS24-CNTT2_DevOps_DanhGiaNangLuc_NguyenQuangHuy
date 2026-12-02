# Bài làm DevOps – ShopLite

Họ tên: Nguyễn Quang Huy
Mã sinh viên: (sinh viên tự điền)
Lớp: HN-KS24-CNTT2
Repository: https://github.com/HuyQuang2601/HN-KS24-CNTT2_DevOps_DanhGiaNangLuc_NguyenQuangHuy

## Pha 1 (không dùng AI) – tự đánh dấu phần đã push trước mốc 1

- [x] 4.1.1 Git  - [x] 4.1.2 Nginx  - [x] 4.1.3 PostgreSQL
- [x] 4.2.1 Dockerfile  - [x] 4.2.2 docker-compose  - [x] 4.2.3 CI

## Pha 2 (được dùng AI)

### Báo cáo sự cố hệ thống junior/

| # | Hiện tượng (lỗi gì, xem ở đâu) | Nguyên nhân | Cách sửa | Kiểm chứng bằng lệnh nào |
|---|---|---|---|---|
| 1 | `docker compose -f junior/docker-compose.yml up -d` báo lỗi không tìm thấy service `api` (`service "web" depends on undefined service "api"`). | Trong `junior/docker-compose.yml`, service `web` khai báo `depends_on: - api`, nhưng tên service ứng dụng là `shop`. | Đổi `depends_on` của `web` thành chờ `shop` với điều kiện `condition: service_healthy`. | `docker compose -f junior/docker-compose.yml config` và `docker compose -f junior/docker-compose.yml ps` |
| 2 | Container `web` lỗi mount volume khi khởi động (`cannot mount directory onto file` tại `/etc/nginx/conf.d/default.conf`, xem qua `docker compose up` / `docker logs`). | Trong `junior/docker-compose.yml`, `web` mount thư mục `./nginx` vào đường dẫn tệp `/etc/nginx/conf.d/default.conf:ro`. | Sửa thành mount đúng tệp `./nginx/default.conf:/etc/nginx/conf.d/default.conf:ro`. | `docker compose -f junior/docker-compose.yml up -d` và `docker inspect shoplite-tk-web-1` |
| 3 | `shop` lỗi kết nối PostgreSQL khi khởi động lần đầu trên volume trống (`FATAL: database "shoplite" does not exist` và `Connection refused`, xem trong `docker compose logs shop`). | `db` đặt `POSTGRES_DB: shop` trong khi `shop` cấu hình `DB_NAME: shoplite`; đồng thời `db` chưa có `healthcheck` nên `shop` chạy trước khi PostgreSQL sẵn sàng. | Sửa `POSTGRES_DB: shoplite` khớp với `DB_NAME`, thêm `healthcheck` (`pg_isready -U shoplite -d shoplite`) cho `db`, và đặt `shop` phụ thuộc `db` với `condition: service_healthy`. | `docker compose -f junior/docker-compose.yml down -v && docker compose -f junior/docker-compose.yml up -d --build`, kiểm tra `docker inspect shoplite-tk-shop-1 --format "{{.RestartCount}} {{.State.Health.Status}}"` cho `0 healthy` |
| 4 | Truy cập `http://localhost:8085/api/products` qua Nginx trả về `502 Bad Gateway` (xem qua `curl` và `docker compose logs web`). | `junior/nginx/default.conf` cấu hình `proxy_pass http://shop:8080;`, nhưng `shop` chạy ở cổng `9090` (`SERVER_PORT: "9090"`). | Sửa `proxy_pass http://shop:9090;` trong `junior/nginx/default.conf`. | `curl -i http://localhost:8085/api/products` trả HTTP 200; `curl -s http://localhost:8085/actuator/health` trả `UP` và `db` là `UP` |
| 5 | Container `shop` bị đánh dấu `unhealthy` khi kiểm tra trạng thái (`docker compose ps`). | `app/Dockerfile` có `HEALTHCHECK` gọi cổng `8080`, trong khi ở `junior/` dịch vụ `shop` lắng nghe cổng `9090` (`SERVER_PORT: "9090"`). | Ghi đè `healthcheck` trong `junior/docker-compose.yml` cho `shop` để kiểm tra `http://localhost:9090/actuator/health`. | `docker compose -f junior/docker-compose.yml ps` thấy cả `db` và `shop` đều `(healthy)` |
| 6 | Nâng cao (4.3.4 a, b): thiếu `restart` policy cho 3 dịch vụ và chưa giới hạn bộ nhớ cho `shop`. | `junior/docker-compose.yml` chưa khai báo `restart` và `mem_limit` cho `shop`; chỉ `web` mở cổng `8085:80`. | Thêm `restart: unless-stopped` cho `db`, `shop`, `web` và `mem_limit: 512m` cho `shop` (không mở cổng host cho `db` và `shop`). | `docker inspect shoplite-tk-shop-1 --format "{{.HostConfig.Memory}} {{.HostConfig.RestartPolicy.Name}} {{json .NetworkSettings.Ports}}"` |

### Pipeline phát hành (release.yml): lỗi đã sửa

1. **Sai sự kiện kích hoạt (`on`)**: Đang dùng `on: release: types: [published]`, không chạy khi push tag `phat-hanh-*`. Đã sửa thành `on: push: tags: ['phat-hanh-*']`.
2. **Thiếu quyền đẩy package lên GHCR**: `permissions` chỉ có `contents: read`, gây lỗi `403 Forbidden` khi push lên `ghcr.io`. Đã bổ sung `packages: write`.
3. **Lỗi `actions/setup-java@v4` thiếu `distribution`**: Không chỉ định `distribution: temurin` nên step setup Java bị lỗi thiếu input bắt buộc. Đã thêm `distribution: temurin` và `cache: gradle`.
4. **Lỗi `gradlew: command not found` trên Linux**: Lệnh `run: gradlew test` không có `./` và chưa đảm bảo quyền thực thi. Đã sửa thành `chmod +x gradlew && ./gradlew test --no-daemon`.
5. **Không đẩy image (`push: false`)**: `docker/build-push-action@v6` đang đặt `push: false` nên image chỉ build cục bộ mà không lên GHCR. Đã đổi thành `push: true`.
6. **Tên tài khoản GHCR viết hoa (`github.repository_owner`)**: Tài khoản `HuyQuang2601` có chữ hoa khiến tag `ghcr.io/HuyQuang2601/...` không hợp lệ theo chuẩn Docker/OCI (yêu cầu chữ thường). Đã thêm bước chuyển `github.repository_owner` sang chữ thường bằng `tr '[:upper:]' '[:lower:]'`.
7. **Nâng cao (4.3.4 c, d)**: Tách thành job `test` và job `image` với `needs: test` để chỉ đẩy image khi test xanh; gắn thêm tag `ghcr.io/<owner>/shoplite-shop:latest`; thêm `ARG APP_VERSION=dev` và `ENV APP_VERSION=${APP_VERSION}` vào `app/Dockerfile` rồi truyền `build-args: APP_VERSION=${{ github.ref_name }}` trong `release.yml` để `/api/version` trả đúng tên tag phát hành.

### Nhật ký dùng AI

| # | Bạn hỏi AI điều gì | AI gợi ý gì | Bạn giữ / sửa / bỏ, vì sao |
|---|---|---|---|
| 1 | Rà soát các lỗi trong `junior/docker-compose.yml` và `junior/nginx/default.conf` khiến `docker compose up` không chạy được và Nginx không proxy tới `shop`. | Liệt kê 5 lỗi: sai `depends_on: api`, mount thư mục `./nginx` vào tệp `default.conf`, lệch `POSTGRES_DB=shop` vs `DB_NAME=shoplite`, thiếu `healthcheck` cho `db` và `shop` (cổng `9090`), và `proxy_pass` sai cổng `8080` thay vì `9090`. Đề xuất thêm `restart: unless-stopped` và `mem_limit: 512m` cho `shop`. | **Giữ** toàn bộ phần sửa lỗi vì đã kiểm chứng thực tế bằng `docker compose up -d --build` trên volume trống: `db` và `shop` đều đạt `healthy`, `RestartCount=0`, `GET /api/products` qua cổng `8085` trả HTTP 200. |
| 2 | Phân tích các lỗi trong `.github/workflows/release.yml` để pipeline chạy khi push tag `phat-hanh-*`, đẩy được image lên GHCR và đáp ứng các mục nâng cao 4.3.4 c, d. | Sửa trigger sang `push.tags: ['phat-hanh-*']`, thêm `packages: write`, thêm `distribution: temurin` cho `setup-java`, sửa `./gradlew test`, bật `push: true`, chuyển `github.repository_owner` sang chữ thường, tách job `image` với `needs: test`, gắn thêm tag `latest`, và dùng `ARG APP_VERSION` + `build-args` để gắn phiên bản theo tag. | **Giữ** phần cấu hình pipeline và `ARG APP_VERSION` sau khi đã kiểm chứng build local với `--build-arg APP_VERSION=phat-hanh-1` cho `/api/version` trả đúng `{"version":"phat-hanh-1"}`; phần chạy thực tế trên GitHub Actions cần push commit và tag `phat-hanh-*` lên GitHub để xác nhận xanh và chuyển package sang Public. |
| 3 | Tối ưu thời gian build `app/Dockerfile` khi `docker build` tải `gradle-8.10.2-bin.zip` quá chậm. | Dùng trực tiếp lệnh `gradle` có sẵn trong base image `gradle:8.10.2-jdk17-jammy` thay vì `./gradlew` tải lại bản Gradle wrapper bên trong container. | **Giữ** cho `app/Dockerfile` vì `gradle:8.10.2-jdk17-jammy` đã cài sẵn đúng Gradle 8.10.2, giúp `docker build` nhanh hơn và tránh lỗi mạng khi build; vẫn giữ `./gradlew` trong `ci.yml` và `release.yml`. |
