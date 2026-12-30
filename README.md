# IP Xorshift128 giao tiếp AXI4-Lite

Đề tài môn Thiết kế hệ thống nhúng của Đồng Minh Quyền, DT070136, lớp L01.

Lõi VHDL sinh một từ 32 bit sau mỗi cạnh lên khi được cho phép. Ngoại vi AXI4-Lite dùng các thanh ghi CTRL, STATUS và DATA để MicroBlaze điều khiển và đọc mẫu. Thiết kế được kiểm thử trên Vivado và Vitis 2019.2 với Arty A7-35T.

| Thư mục | Nội dung |
| --- | --- |
| [rtl](rtl/) | Lõi Xorshift128 và ngoại vi AXI4-Lite |
| [sim](sim/) | Testbench VHDL và dữ liệu đối chiếu theo chu kỳ |
| [axi_vip](axi_vip/) | Testbench SystemVerilog, dạng sóng và log AXI VIP |
| [vivado](vivado/) | Tcl, ràng buộc chân, bitstream và gói dự án |
| [sw](sw/) | Mã C, tệp XSA, ELF, gói Vitis và kết quả UART |

[Báo cáo thực hành](docs/Bao_cao_Xorshift128_DT070136.pdf) trình bày sơ đồ, bản đồ thanh ghi và trình tự kiểm thử. AXI VIP đối chiếu 16/16 mẫu STEP. Chương trình chạy trên MicroBlaze truyền 16/16 mẫu khớp qua UART COM10 ở 115200 baud.
