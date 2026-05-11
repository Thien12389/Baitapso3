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