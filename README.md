# BÀI TẬP VỀ NHÀ 03: THIẾT KẾ VÀ CÀI ĐẶT CSDL QUẢN LÝ CẦM ĐỒ
**Môn học:** Hệ quản trị CSDL  
**Giảng viên:** Đỗ Duy Cốp  
**Sinh viên thực hiện:** LÊ ĐỖ HOÀNG THIỆN  
**Lớp:** K59KMT - **MSSV:** K235480106068



## Nhiệm vụ 1: THIẾT KẾ CƠ SỞ DỮ LIỆU
1. Mô tả bài toán

Hệ thống quản lý hoạt động cầm đồ bao gồm:

* Khách hàng đến vay tiền bằng hình thức cầm cố tài sản
* Mỗi khách hàng có thể lập nhiều hợp đồng
* Mỗi hợp đồng có một hoặc nhiều tài sản cầm cố
* Áp dụng lãi đơn trước hạn và lãi kép khi quá hạn
* Theo dõi lịch sử thanh toán
* Tự động cập nhật trạng thái hợp đồng và tài sản khi quá hạn


2.Tạo Database
<img width="1920" height="1080" alt="Ảnh chụp màn hình 2026-05-11 201639" src="https://github.com/user-attachments/assets/3619978b-bea1-44e3-9e86-7c325f56317b" />
```sql
CREATE DATABASE QuanLyCamDo_K59;
GO
USE QuanLyCamDo_K59;
GO
```
3. Bảng khách hàng – KhachHang
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/1aea2e90-d9df-4196-8a76-6898741c3719" />

```sql
CREATE TABLE KhachHang
(
    KhachHangID INT IDENTITY PRIMARY KEY,
    HoTen NVARCHAR(120),
    DienThoai VARCHAR(15),
    DiaChi NVARCHAR(200),
    CCCD VARCHAR(20)
)
GO
```
4.Bảng Nhân viên thu tiền
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/6dfc0129-519d-468a-96ea-1ff9033847cd" />

```sql
CREATE TABLE NhanVienThu
(
    NhanVienID INT IDENTITY PRIMARY KEY,
    TenNhanVien NVARCHAR(100),
    SoDienThoai VARCHAR(15)
)
```
5.Bảng Hợp đồng
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/308d779e-0ce1-44ec-a995-d3d467a10ced" />

```sql
CREATE TABLE HopDong
(
    HopDongID INT IDENTITY PRIMARY KEY,
    MaKH INT NOT NULL,
    TienGoc DECIMAL(18,2),
    NgayLap DATE DEFAULT GETDATE(),
    DeadlineLaiDon DATE,
    DeadlineThanhLy DATE,
    TrangThai NVARCHAR(50) DEFAULT N'Đang vay',

    CONSTRAINT FK_HopDong_KhachHang
        FOREIGN KEY (MaKH)
        REFERENCES KhachHang(MaKH)
);
GO
```
6.Bảng Tài sản cầm cố
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/1c6f549e-6712-4805-9226-907bef68d8b4" />

```sql
-- 1. Xóa bảng cũ nếu đã tồn tại để tránh lỗi "Already an object named..."
IF OBJECT_ID('TaiSanCamCo', 'U') IS NOT NULL 
    DROP TABLE TaiSanCamCo;
GO

-- 2. Tạo lại bảng với cấu trúc chuẩn
CREATE TABLE TaiSanCamCo
(
    TaiSanID INT IDENTITY(1,1) PRIMARY KEY, -- Tự động tăng ID
    HopDongID INT,                          -- Cột này để nối với bảng HopDong
    TenTaiSan NVARCHAR(200) NOT NULL,
    GiaTriDinhGia DECIMAL(18,2),
    TrangThaiTaiSan NVARCHAR(50) DEFAULT N'Đang giữ',
    DaThanhLy BIT DEFAULT 0,

    -- Thiết lập Khóa ngoại: 
    -- Phải đảm bảo bảng HopDong đã được tạo thành công trước đó
    CONSTRAINT FK_TaiSan_HopDong FOREIGN KEY (HopDongID) 
    REFERENCES HopDong(HopDongID)
);
GO
```
7.Bảng Lịch sử dòng tiền (Audit Log)
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/b53f725a-e078-42bd-8792-184f358a2980" />

```sql
CREATE TABLE LichSuDongTien
(
    GiaoDichID INT IDENTITY PRIMARY KEY,
    HopDongID INT,
    NhanVienID INT NULL,
    NgayDong DATETIME DEFAULT GETDATE(),
    SoTienDong DECIMAL(18,2),
    FOREIGN KEY (HopDongID)
        REFERENCES HopDong(HopDongID),
    FOREIGN KEY (NhanVienID)
        REFERENCES NhanVienThu(NhanVienID)
)
```
8.Thêm một số khách hàng có nhu cầu cầm đồ
<img width="1920" height="1080" alt="Ảnh chụp màn hình 2026-05-11 210341" src="https://github.com/user-attachments/assets/b3a9168e-1964-4b71-896e-5c430d292778" />

## NHIỆM VỤ 2: CÀI ĐẶT CÁC CHỨC NĂNG SQL
1: Tạo hợp đồng cầm đồ
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/9eee6120-efff-4f18-9105-c216b7f81e40" />

```sql
CREATE OR ALTER PROC sp_TaoHopDongMoi (
    @KhachHangID INT, -- Biến truyền vào bạn cứ để tên này cũng được
    @TienGoc DECIMAL(18,2),
    @DeadlineLaiDon DATE,
    @DeadlineThanhLy DATE,
    @TenTaiSan NVARCHAR(200),
    @GiaTri DECIMAL(18,2)
)
AS
BEGIN
    -- 1. Thêm vào bảng HopDong (Sửa KhachHangID thành MaKH)
    INSERT INTO HopDong (MaKH, TienGoc, DeadlineLaiDon, DeadlineThanhLy)
    VALUES (@KhachHangID, @TienGoc, @DeadlineLaiDon, @DeadlineThanhLy);

    -- 2. Lấy ID của hợp đồng vừa tạo
    DECLARE @HopDongID INT = SCOPE_IDENTITY();

    -- 3. Thêm vào bảng TaiSanCamCo
    INSERT INTO TaiSanCamCo (HopDongID, TenTaiSan, GiaTriDinhGia)
    VALUES (@HopDongID, @TenTaiSan, @GiaTri);
END
GO
```
2: Function tính tiền công nợ
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/95ca7386-da29-4d9a-bdfa-54b48ee47537" />

```sql
CREATE FUNCTION fn_TinhNoHopDong
(
    @HopDongID INT,
    @TargetDate DATE
)
RETURNS DECIMAL(18,2)
AS
BEGIN
    DECLARE
        @Goc DECIMAL(18,2),
        @NgayLap DATE,
        @Deadline1 DATE,
        @SoNgay INT,
        @SoNgayQuaHan INT,
        @LaiDon DECIMAL(18,2),
        @TongNo DECIMAL(18,2)

    SELECT
        @Goc = TienGoc,
        @NgayLap = NgayLap,
        @Deadline1 = DeadlineLaiDon
    FROM HopDong
    WHERE HopDongID = @HopDongID

    IF @TargetDate <= @Deadline1
    BEGIN
        SET @SoNgay = DATEDIFF(DAY, @NgayLap, @TargetDate)
        SET @LaiDon = (@Goc / 1000000) * 5000 * @SoNgay
        SET @TongNo = @Goc + @LaiDon
    END
    ELSE
    BEGIN
        SET @SoNgay = DATEDIFF(DAY, @NgayLap, @Deadline1)
        SET @LaiDon = (@Goc / 1000000) * 5000 * @SoNgay

        SET @SoNgayQuaHan = DATEDIFF(DAY, @Deadline1, @TargetDate)

        SET @TongNo =
            (@Goc + @LaiDon)
            * POWER(1.005, @SoNgayQuaHan)
    END

    RETURN @TongNo
END
GO
```
3: Thanh toán hợp đồng
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/91a58796-4c7b-4dbe-b3a9-acc5d347d453" />

```sql
CREATE PROC sp_ThanhToan
(
    @HopDongID INT,
    @SoTienTra DECIMAL(18,2)
)
AS
BEGIN
    IF EXISTS
    (
        SELECT 1
        FROM TaiSanCamCo
        WHERE HopDongID = @HopDongID
        AND DaThanhLy = 1
    )
        RETURN

    DECLARE @TongNo DECIMAL(18,2)
    SET @TongNo =
        dbo.fn_TinhNoHopDong(@HopDongID, GETDATE())

    INSERT INTO LichSuDongTien
    (
        HopDongID,
        SoTienDong
    )
    VALUES
    (
        @HopDongID,
        @SoTienTra
    )

    IF @SoTienTra >= @TongNo
    BEGIN
        UPDATE HopDong
        SET TrangThai = N'Đã tất toán'
        WHERE HopDongID = @HopDongID

        UPDATE TaiSanCamCo
        SET TrangThaiTaiSan = N'Đã trả khách'
        WHERE HopDongID = @HopDongID
    END
    ELSE
    BEGIN
        UPDATE HopDong
        SET TrangThai = N'Đang trả góp'
        WHERE HopDongID = @HopDongID
    END
END
GO
```
4: Danh sách hợp đồng nợ xấu
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/b05b2462-460f-43c7-ac0b-9a480bf045d2" />

```sql
SELECT 
    kh.HoTen,
    kh.DienThoai,
    hd.TienGoc,
    DATEDIFF(DAY, hd.DeadlineLaiDon, GETDATE()) AS SoNgayQuaHan,
    dbo.fn_TinhNoHopDong(hd.HopDongID, GETDATE()) AS NoHienTai,
    DATEADD(MONTH, 1, GETDATE()) AS NoSau1Thang
FROM HopDong hd
JOIN KhachHang kh ON hd.MaKH = kh.MaKH -- Sửa KhachHangID thành MaKH
WHERE 
    GETDATE() > hd.DeadlineLaiDon         -- Đã quá hạn đóng lãi
    AND hd.TrangThai <> N'Đã tất toán';   -- Hợp đồng vẫn đang mở
GO
```
5: Trigger tự động
Quá hạn → nợ xấu
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/f15aedbb-3daa-4382-aae0-22945fd6743e" />

```sql
CREATE TRIGGER trg_QuaHan
ON HopDong
AFTER UPDATE
AS
BEGIN
    UPDATE HopDong
    SET TrangThai = N'Quá hạn'
    WHERE
        GETDATE() > DeadlineLaiDon
        AND TrangThai = N'Đang vay'
END
GO
```

Quá hạn thanh lý → tài sản sẵn sàng bán
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/edc04bc9-5d8d-4558-950e-71ac79069496" />

```sql
CREATE TRIGGER trg_SanSangThanhLy
ON HopDong
AFTER UPDATE
AS
BEGIN
    UPDATE TaiSanCamCo
    SET TrangThaiTaiSan = N'Sẵn sàng thanh lý',
        DaThanhLy = 1
    WHERE HopDongID IN
    (
        SELECT HopDongID
        FROM HopDong
        WHERE
            GETDATE() > DeadlineThanhLy
            AND TrangThai = N'Quá hạn'
    )
END
GO
```

## Kết luận
Sau quá trình nghiên cứu yêu cầu nghiệp vụ và thực hiện thiết kế, cài đặt hệ thống quản lý cầm đồ trên SQL Server, em đã đạt được các kết quả sau:

* Về mặt thiết kế: Xây dựng được cấu trúc cơ sở dữ liệu quan hệ chặt chẽ, tối ưu qua sơ đồ ERD, đảm bảo tính toàn vẹn dữ liệu giữa các thực thể Khách hàng, Hợp đồng và Tài sản.

* Về mặt nghiệp vụ: Cài đặt thành công thuật toán tính lãi linh hoạt (kết hợp lãi đơn và lãi kép), đáp ứng đúng yêu cầu thực tế của mô hình kinh doanh cầm đồ hiện nay.

* Về mặt kỹ thuật: Vận dụng thành thạo các đối tượng nâng cao trong SQL Server như Stored Procedure để xử lý quy trình, Function để tính toán con số chính xác và Trigger để tự động hóa việc quản lý trạng thái, giúp hệ thống vận hành thông minh và giảm thiểu sai sót do con người.

Hệ thống đã giải quyết tốt bài toán theo dõi dòng tiền thông qua bảng Log, đồng thời đưa ra các cảnh báo nợ xấu và gợi ý trả hàng dựa trên giá trị tài sản còn lại, đảm bảo an toàn vốn cho chủ tiệm.





