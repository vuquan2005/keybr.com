#!/usr/bin/env zsh

# Đường dẫn tới các file
FILE="packages/keybr-generators/dictionaries/dictionary-vi.csv.gz"
IGNORE_FILE="ignored_words.txt" # File lưu danh sách các từ đã quyết định giữ lại

# Kiểm tra xem file từ điển có tồn tại không
if [[ ! -f "$FILE" ]]; then
    echo "Lỗi: Không tìm thấy file '$FILE'"
    exit 1
fi

# Tạo file ignore nếu chưa có để tránh lỗi khi đọc
touch "$IGNORE_FILE"

# Tạo một file tạm để lưu danh sách các từ người dùng đồng ý xóa
TEMP_DEL=$(mktemp)

echo "Đang tìm kiếm các từ khớp với regex '^[a-zA-Z]+,\d+$'..."

# Trích xuất các dòng khớp.
# Nếu IGNORE_FILE có dữ liệu (-s), dùng grep -v để loại trừ các từ đã bỏ qua trước đó.
if [[ -s "$IGNORE_FILE" ]]; then
    matches=("${(@f)$(zgrep -E '^[a-zA-Z]+,[0-9]+$' "$FILE" | grep -v -x -F -f "$IGNORE_FILE")}")
else
    matches=("${(@f)$(zgrep -E '^[a-zA-Z]+,[0-9]+$' "$FILE")}")
fi

# Kiểm tra nếu mảng trống
if [[ ${#matches[@]} -eq 0 || -z "${matches[1]}" ]]; then
    echo "Tuyệt vời! Không tìm thấy từ nào mới (hoặc tất cả các từ đều đã nằm trong danh sách bỏ qua)."
    rm -f "$TEMP_DEL"
    exit 0
fi

total_matches=${#matches[@]}
echo "Tìm thấy $total_matches từ cần duyệt. Bắt đầu (duyệt từ cuối lên):"
echo "------------------------------------------------"

# Sử dụng vòng lặp lùi từ phần tử cuối cùng (total_matches) về 1
for (( i=$total_matches; i>0; i-- )); do
    line="${matches[i]}"

    echo -n "[$i/$total_matches] Xóa '$line'? [y(Có) / n(Không & Bỏ qua) / w(Lưu & Thoát) / q(Hủy toàn bộ)]: "
    read -k 1 choice
    echo "" # Xuống dòng cho đẹp

    case "$choice" in
        y|Y)
            echo "$line" >> "$TEMP_DEL"
            ;;
        n|N)
            echo "$line" >> "$IGNORE_FILE" # Lưu vào danh sách bỏ qua
            continue
            ;;
        w|W)
            echo "Đã chọn 'W'. Dừng quá trình hỏi và tiến hành cập nhật file."
            break
            ;;
        q|Q)
            echo "Đã hủy thao tác. File gốc được giữ nguyên."
            rm -f "$TEMP_DEL"
            exit 0
            ;;
        *)
            echo "-> Ký tự không hợp lệ, mặc định giữ lại và bỏ qua vào lần sau."
            echo "$line" >> "$IGNORE_FILE" # Ký tự lạ cũng mặc định bỏ qua
            ;;
    esac
done

echo "------------------------------------------------"

# Cập nhật file từ điển nếu có từ cần xóa
if [[ -s "$TEMP_DEL" ]]; then
    del_count=$(wc -l < "$TEMP_DEL" | tr -d ' ')
    echo "Đang tiến hành xóa $del_count từ khỏi file $FILE..."

    TEMP_NEW=$(mktemp)

    zcat "$FILE" | grep -v -x -F -f "$TEMP_DEL" | gzip > "$TEMP_NEW"
    mv "$TEMP_NEW" "$FILE"

    echo "✅ Đã cập nhật file thành công!"
else
    echo "Không có từ nào được chọn để xóa. File gốc giữ nguyên."
fi

# Dọn dẹp file tạm
rm -f "$TEMP_DEL"
