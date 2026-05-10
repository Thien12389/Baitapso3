# BÀI TẬP VỀ NHÀ 03: THIẾT KẾ VÀ CÀI ĐẶT CSDL QUẢN LÝ CẦM ĐỒ
**Môn học:** Hệ quản trị CSDL  
**Giảng viên:** Đỗ Duy Cốp  
**Sinh viên thực hiện:** LÊ ĐỖ HOÀNG THIỆN  
**Lớp:** K59KMT - **MSSV:** K235480106068

---

## 1. Mô tả bài toán và Thiết kế CSDL
Bài toán yêu cầu thiết kế hệ thống quản lý hợp đồng cầm đồ với cơ chế lãi suất linh hoạt (lãi đơn và lãi kép) cùng các ràng buộc tự động về trạng thái tài sản và hợp đồng.

### Sơ đồ thực thể mối quan hệ (ERD)
Hệ thống được thiết kế gồm 4 bảng chính:
- **KhachHang**: Lưu thông tin cá nhân khách hàng.
- **HopDong**: Quản lý các khoản vay, thời hạn (Deadline) và trạng thái.
- **TaiSanTheChap**: Quản lý chi tiết các món đồ khách cầm cố (1 hợp đồng có thể có nhiều tài sản).
- **LichSuTraNo**: Ghi lại chi tiết dòng tiền mỗi lần khách trả nợ để đảm bảo tính minh bạch (Audit Log).

<img width="1920" height="1080" alt="Ảnh chụp màn hình 2026-05-10 214553" src="https://github.com/user-attachments/assets/42641bf5-510a-435a-ac71-c2efe3e30cb3" />
Ảnh cho thấy hệ thống đã khởi tạo thành công 4 bảng và nạp dữ liệu mẫu ban đầu mà không có lỗi.

*Chú thích: Sơ đồ ERD thể hiện mối quan hệ 1-n giữa Khách hàng - Hợp đồng và Hợp đồng - Tài sản/Lịch sử trả nợ.*
```sql
-- 0. TẠO CƠ SỞ DỮ LIỆU
CREATE DATABASE [QuanLyCamDo_K235480106068];
GO
USE [QuanLyCamDo_K235480106068];
GO

-- 1. TẠO CÁC BẢNG VÀ RÀNG BUỘC KHÓA NGOẠI
-- Bảng Khách Hàng
CREATE TABLE [KhachHang] (
    [MaKH] INT IDENTITY(1,1) PRIMARY KEY,
    [TenKH] NVARCHAR(100),
    [SoDienThoai] VARCHAR(15),
    [DiaChi] NVARCHAR(200)
);

-- Bảng Hợp Đồng
-- TrangThaiHD: 0 - Đang vay, 1 - Quá hạn (nợ xấu), 2 - Đã thanh toán, 3 - Đã thanh lý
CREATE TABLE [HopDong] (
    [MaHD] INT IDENTITY(1,1) PRIMARY KEY,
    [MaKH] INT FOREIGN KEY REFERENCES [KhachHang]([MaKH]),
    [NgayVay] DATE,
    [TongGoc] MONEY,
    [Deadline1] DATE,
    [Deadline2] DATE,
    [TrangThaiHD] INT DEFAULT 0 
);

-- Bảng Tài Sản Thế Chấp (1 Hợp đồng có thể có nhiều tài sản)
-- TrangThaiTS: 0 - Đang cầm cố, 1 - Đã trả khách, 2 - Sẵn sàng thanh lý, 3 - Đã bán thanh lý
CREATE TABLE [TaiSanTheChap] (
    [MaTS] INT IDENTITY(1,1) PRIMARY KEY,
    [MaHD] INT FOREIGN KEY REFERENCES [HopDong]([MaHD]),
    [TenTaiSan] NVARCHAR(200),
    [GiaTriDinhGia] MONEY,
    [TrangThaiTS] INT DEFAULT 0
);

-- Bảng Lịch Sử Trả Nợ (Audit Log)
CREATE TABLE [LichSuTraNo] (
    [MaGD] INT IDENTITY(1,1) PRIMARY KEY,
    [MaHD] INT FOREIGN KEY REFERENCES [HopDong]([MaHD]),
    [NgayTra] DATE,
    [SoTienTra] MONEY,
    [NguoiThuTien] NVARCHAR(100)
);
GO
-- 2. THÊM DỮ LIỆU MẪU (SAMPLE DATA)
INSERT INTO [KhachHang] ([TenKH], [SoDienThoai], [DiaChi])
VALUES 
(N'Nguyễn Văn A', '0901234567', N'Hà Nội'),
(N'Trần Thị B', '0912345678', N'Hà Nam');

-- Thêm hợp đồng (HĐ 1 đang vay, HĐ 2 cố tình set Nợ xấu để test)
INSERT INTO [HopDong] ([MaKH], [NgayVay], [TongGoc], [Deadline1], [Deadline2], [TrangThaiHD])
VALUES 
(1, '2024-05-01', 10000000, '2024-05-15', '2024-05-30', 0),
(2, '2024-04-01', 50000000, '2024-04-15', '2024-04-30', 1); 

-- Thêm tài sản
INSERT INTO [TaiSanTheChap] ([MaHD], [TenTaiSan], [GiaTriDinhGia], [TrangThaiTS])
VALUES 
(1, N'Laptop Dell XPS', 15000000, 0),
(2, N'Xe máy SH 150i', 60000000, 0),
(2, N'Điện thoại iPhone 15', 20000000, 0);

-- Thêm Lịch sử trả nợ (Khách A đến trả bớt 2 triệu)
INSERT INTO [LichSuTraNo] ([MaHD], [NgayTra], [SoTienTra], [NguoiThuTien])
VALUES 
(1, '2024-05-10', 2000000, N'Lê Đỗ Hoàng Thiện');
GO

-- 3. XEM KẾT QUẢ (CHẠY ĐỂ CHỤP ẢNH)
SELECT * FROM [KhachHang];
SELECT * FROM [HopDong];
SELECT * FROM [TaiSanTheChap];
SELECT * FROM [LichSuTraNo];
GO
```

## 2. Quá trình triển khai và Cài đặt

### Bước 1: Khởi tạo cấu trúc các bảng
Em sử dụng các ràng buộc khóa chính (PK), khóa ngoại (FK) và các kiểu dữ liệu `MONEY`, `DATE` để tối ưu cho việc tính toán tài chính.

**Code SQL khởi tạo:**
```sql
-- Code tạo bảng và thêm dữ liệu mẫu (Sample Data)
-- (Đoạn code này đã được em đóng gói chi tiết trong file QuanLyCamDo.sql đính kèm)
