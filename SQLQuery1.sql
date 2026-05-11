/* BÀI TẬP VỀ NHÀ 03: HỆ THỐNG QUẢN LÝ CẦM ĐỒ
   Sinh viên: LÊ ĐỖ HOÀNG THIỆN
   Lớp: K59KMT - MSSV: K235480106068
*/

-- 1. TẠO DATABASE
CREATE DATABASE QuanLyCamDo_K59;
GO
USE QuanLyCamDo_K59;
GO

-- 2. TẠO CẤU TRÚC BẢNG (TABLES)
-- Bảng Khách hàng
CREATE TABLE KhachHang (
    MaKH INT IDENTITY(1,1) PRIMARY KEY,
    HoTen NVARCHAR(100),
    DienThoai VARCHAR(15),
    DiaChi NVARCHAR(200),
    CCCD VARCHAR(20)
);

-- Bảng Nhân viên thu tiền
CREATE TABLE NhanVienThu (
    NhanVienID INT IDENTITY(1,1) PRIMARY KEY,
    TenNhanVien NVARCHAR(100)
);

-- Bảng Hợp đồng
CREATE TABLE HopDong (
    HopDongID INT IDENTITY(1,1) PRIMARY KEY,
    MaKH INT FOREIGN KEY REFERENCES KhachHang(MaKH),
    TienGoc DECIMAL(18,2),
    NgayLap DATETIME DEFAULT GETDATE(),
    DeadlineLaiDon DATE,    -- Hạn tính lãi đơn (Deadline 1)
    DeadlineThanhLy DATE,   -- Hạn thanh lý (Deadline 2)
    TrangThai NVARCHAR(50) DEFAULT N'Đang vay' 
    -- Trạng thái: Đang vay, Quá hạn, Đã tất toán, Đã thanh lý
);

-- Bảng Tài sản cầm cố
CREATE TABLE TaiSanCamCo (
    TaiSanID INT IDENTITY(1,1) PRIMARY KEY,
    HopDongID INT FOREIGN KEY REFERENCES HopDong(HopDongID),
    TenTaiSan NVARCHAR(200),
    GiaTriDinhGia DECIMAL(18,2),
    TrangThaiTaiSan NVARCHAR(50) DEFAULT N'Đang cầm cố',
    DaThanhLy BIT DEFAULT 0
);

-- Bảng Lịch sử đóng tiền (Audit Log)
CREATE TABLE LichSuDongTien (
    LogID INT IDENTITY(1,1) PRIMARY KEY,
    HopDongID INT FOREIGN KEY REFERENCES HopDong(HopDongID),
    NgayDong DATETIME DEFAULT GETDATE(),
    SoTienDong DECIMAL(18,2),
    NhanVienID INT FOREIGN KEY REFERENCES NhanVienThu(NhanVienID)
);
GO

-- 3. HÀM TÍNH NỢ (FUNCTION) - Lãi đơn & Lãi kép
CREATE OR ALTER FUNCTION dbo.fn_TinhNoHopDong (
    @HopDongID INT,
    @NgayKiemTra DATETIME
)
RETURNS DECIMAL(18,2)
AS
BEGIN
    DECLARE @TienGoc DECIMAL(18,2), @NgayLap DATETIME, @Deadline1 DATE;
    DECLARE @TongNo DECIMAL(18,2), @SoNgayVay INT, @SoNgayQuaHan INT;

    SELECT @TienGoc = TienGoc, @NgayLap = NgayLap, @Deadline1 = DeadlineLaiDon 
    FROM HopDong WHERE HopDongID = @HopDongID;

    -- Trường hợp 1: Trong hạn (Lãi đơn 5000đ/1tr/ngày)
    IF @NgayKiemTra <= @Deadline1
    BEGIN
        SET @SoNgayVay = DATEDIFF(DAY, @NgayLap, @NgayKiemTra);
        SET @TongNo = @TienGoc + (@TienGoc / 1000000 * 5000 * @SoNgayVay);
    END
    -- Trường hợp 2: Quá hạn (Lãi kép 0.5%/ngày dựa trên Gốc + Lãi đơn tích lũy)
    ELSE
    BEGIN
        DECLARE @LaiDonTichLuy DECIMAL(18,2);
        SET @SoNgayVay = DATEDIFF(DAY, @NgayLap, @Deadline1);
        SET @LaiDonTichLuy = (@TienGoc / 1000000 * 5000 * @SoNgayVay);
        
        SET @SoNgayQuaHan = DATEDIFF(DAY, @Deadline1, @NgayKiemTra);
        -- Công thức lãi kép: (Gốc + Lãi cũ) * (1 + 0.5%)^n
        SET @TongNo = (@TienGoc + @LaiDonTichLuy) * POWER(1.005, @SoNgayQuaHan);
    END

    RETURN @TongNo;
END;
GO

-- 4. CÁC STORED PROCEDURE
-- SP tạo hợp đồng mới
CREATE OR ALTER PROC sp_TaoHopDongMoi (
    @MaKH INT, @TienGoc DECIMAL(18,2), @Deadline1 DATE, @Deadline2 DATE,
    @TenTaiSan NVARCHAR(200), @GiaTri DECIMAL(18,2)
) AS BEGIN
    INSERT INTO HopDong (MaKH, TienGoc, DeadlineLaiDon, DeadlineThanhLy)
    VALUES (@MaKH, @TienGoc, @Deadline1, @Deadline2);
    
    DECLARE @NewID INT = SCOPE_IDENTITY();
    INSERT INTO TaiSanCamCo (HopDongID, TenTaiSan, GiaTriDinhGia)
    VALUES (@NewID, @TenTaiSan, @GiaTri);
END;
GO

-- SP Gia hạn hợp đồng (Nhiệm vụ 4 bổ sung)
CREATE OR ALTER PROC sp_GiaHanHopDong (
    @HopDongID INT, @SoNgayGiaHan INT, @NhanVienID INT
) AS BEGIN
    DECLARE @NoHienTai DECIMAL(18,2), @TienGoc DECIMAL(18,2), @TienLai DECIMAL(18,2);
    SET @NoHienTai = dbo.fn_TinhNoHopDong(@HopDongID, GETDATE());
    SELECT @TienGoc = TienGoc FROM HopDong WHERE HopDongID = @HopDongID;
    SET @TienLai = @NoHienTai - @TienGoc;

    -- Khách phải trả hết lãi mới được gia hạn
    INSERT INTO LichSuDongTien (HopDongID, SoTienDong, NhanVienID)
    VALUES (@HopDongID, @TienLai, @NhanVienID);

    UPDATE HopDong SET 
        DeadlineLaiDon = DATEADD(DAY, @SoNgayGiaHan, DeadlineLaiDon),
        DeadlineThanhLy = DATEADD(DAY, @SoNgayGiaHan, DeadlineThanhLy),
        TrangThai = N'Đang vay'
    WHERE HopDongID = @HopDongID;
    
    PRINT N'Gia hạn thành công. Deadline mới: ' + CAST(DATEADD(DAY, @SoNgayGiaHan, GETDATE()) AS VARCHAR);
END;
GO

-- 5. CÁC TRIGGER TỰ ĐỘNG
-- Tự động chuyển trạng thái "Quá hạn"
CREATE OR ALTER TRIGGER trg_CapNhatTrangThai ON HopDong AFTER UPDATE, SELECT AS 
BEGIN
    UPDATE HopDong SET TrangThai = N'Quá hạn' 
    WHERE GETDATE() > DeadlineLaiDon AND TrangThai = N'Đang vay';
END;
GO

-- Tự động chuyển trạng thái "Sẵn sàng thanh lý"
CREATE OR ALTER TRIGGER trg_SanSangThanhLy ON HopDong AFTER UPDATE AS 
BEGIN
    UPDATE TaiSanCamCo SET TrangThaiTaiSan = N'Sẵn sàng thanh lý', DaThanhLy = 1
    WHERE HopDongID IN (SELECT HopDongID FROM HopDong WHERE GETDATE() > DeadlineThanhLy AND TrangThai = N'Quá hạn');
END;
GO

-- 6. DỮ LIỆU MẪU (TEST DATA)
INSERT INTO KhachHang VALUES (N'Lê Đỗ Hoàng Thiện', '0912345678', N'Thái Nguyên', '123456789');
INSERT INTO NhanVienThu VALUES (N'Nhân Viên A');

-- Tạo 1 hợp đồng mẫu
EXEC sp_TaoHopDongMoi 1, 10000000, '2026-05-10', '2026-06-10', N'Xe Honda Vision', 25000000;

-- Truy vấn kiểm tra nợ hiện tại
SELECT *, dbo.fn_TinhNoHopDong(HopDongID, GETDATE()) as NoHienTai FROM HopDong;
