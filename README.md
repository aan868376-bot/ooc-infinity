# OOC Infinity

Ứng dụng Flutter Android hỗ trợ trò chuyện nhập vai với AI, quản lý nhân vật, trí nhớ do người dùng kiểm soát, tạo ảnh và sao lưu dữ liệu.

## Trạng thái hiện tại

Phiên bản nền tảng: 0.2.1.

- Giao diện tối với các mục Trò chuyện, Nhân vật, Trí nhớ và Cài đặt.
- Tạo, sửa và xóa nhân vật.
- Lịch sử hội thoại được lưu cục bộ theo từng nhân vật.
- Trí nhớ riêng theo nhân vật được đưa vào system prompt khi gửi yêu cầu.
- API tương thích OpenAI Chat Completions và Images Generations.
- API key được lưu trong flutter_secure_storage, không nhúng vào mã nguồn.
- Sao lưu/khôi phục JSON; API key không được xuất.
- GitHub Actions kiểm tra mã, chạy unit test và build APK debug.

## Chạy ứng dụng

Cần cài Flutter stable và Android SDK.

```bash
flutter pub get
flutter analyze
flutter test
flutter create --platforms=android --project-name ooc_infinity .
flutter build apk --debug
```

## Cấu hình AI

Mở Cài đặt → Cấu hình AI, sau đó nhập API Base URL, model chat, model tạo ảnh và API key do bạn sở hữu. Với OpenAI, API Base URL mặc định là https://api.openai.com/v1. Model chat cần hỗ trợ /chat/completions; model ảnh cần hỗ trợ /images/generations.

Không commit API key vào GitHub, README, tệp .env hoặc mã nguồn. API usage có thể phát sinh chi phí theo bảng giá và điều khoản của nhà cung cấp; đăng ký ChatGPT không tự động bao gồm API credits.

## Trí nhớ

Trí nhớ là văn bản người dùng chủ động lưu cho từng nhân vật. Ứng dụng gửi nội dung đó cùng system prompt trong yêu cầu chat. Phiên bản hiện tại chưa tự động tóm tắt hoặc tự động trích xuất ký ức từ hội thoại.

## Sao lưu

Nút Sao lưu mở trình chọn vị trí lưu tệp JSON; Khôi phục mở trình chọn tệp để nhập lại bản sao lưu. Tệp sao lưu chứa nhân vật, hội thoại, ảnh, cài đặt và trí nhớ; không chứa API key. Tệp nhập có giới hạn 50 MB. Hãy lưu bản sao lưu ở nơi riêng tư.


## APK Release có chữ ký riêng

Workflow `Android Signed Release` chỉ chạy thủ công trong GitHub Actions và không dùng khóa debug mặc định. Trước khi chạy, cần tạo một keystore riêng và thêm bốn repository secrets sau trong **Settings → Secrets and variables → Actions**:

- `ANDROID_KEYSTORE_BASE64`: nội dung keystore đã mã hóa Base64.
- `ANDROID_KEYSTORE_PASSWORD`: mật khẩu keystore.
- `ANDROID_KEY_ALIAS`: alias của khóa.
- `ANDROID_KEY_PASSWORD`: mật khẩu khóa riêng.

Ví dụ tạo keystore trong môi trường có JDK:

```bash
keytool -genkeypair -v -keystore ooc-infinity-release.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias ooc-infinity
```

Khi keytool hỏi mật khẩu của khóa `ooc-infinity`, nhấn Enter để dùng cùng mật khẩu keystore nếu muốn. Alias phải là `ooc-infinity`. Sau đó mã hóa keystore để dán vào secret:

```bash
base64 -w 0 ooc-infinity-release.jks
```

Không tải tệp `.jks`, `key.properties`, mật khẩu hoặc chuỗi Base64 lên repository. Giữ ít nhất hai bản sao lưu keystore ở nơi riêng tư; mất keystore có thể khiến bạn không thể phát hành bản cập nhật cùng chữ ký cho ứng dụng đã phát hành.

Sau khi tạo đủ bốn secrets, vào **Actions → Android Signed Release → Run workflow**. Workflow sẽ xác thực keystore, cấu hình Gradle dùng khóa riêng, build APK Release và xác minh chữ ký trước khi tải artifact lên. Không chạy workflow này khi chưa tạo đủ secrets.

## Giới hạn hiện tại

- API endpoint cần tương thích OpenAI Chat Completions và Images Generations.
- Tạo ảnh chấp nhận phản hồi dạng URL hoặc b64_json.
- Chưa có streaming token, đăng nhập tài khoản, đồng bộ đám mây, tự động tóm tắt trí nhớ hoặc thư viện ảnh độc lập.
- CI hiện build APK debug để kiểm tra. APK Release ký bằng khóa riêng sẽ được cấu hình sau khi mã nguồn và kiểm thử ổn định.

## Bảo mật

Repository hiện được đặt công khai. Không lưu dữ liệu riêng, API key, keystore hoặc mật khẩu vào repository. Hãy chuyển sang private nếu dự án có mã nguồn hay tài liệu không muốn công khai.
