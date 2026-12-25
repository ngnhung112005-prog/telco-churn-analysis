# telco-churn-analysis
Phân tích khách hàng rời bỏ dịch vụ viễn thông bằng SQL Server và Power BI  
**Công cụ:** SQL Server, Power Query, DAX, Power BI  
**Dữ liệu:** IBM Telco Customer Churn (dữ liệu mô phỏng, 7.043 khách hàng)  
## Quy trình  
Làm sạch dữ liệu trên SQL Server → xây dựng mô hình và measure → dashboard → đề xuất hành động
## Phát hiện chính  
- Tỷ lệ rời bỏ chung: 26,54%
- Xét về nhân khẩu học, khách cao tuổi và khách chưa có bạn đời cũng có tỷ lệ rời bỏ cao hơn đáng kể so với các nhóm còn lại
- Hợp đồng theo tháng có tỷ lệ rời bỏ cao nhất 42,71%, hợp đồng 2 năm chỉ 2,83%
- Những khách hàng mới (thời gian gắn bó 0-12 tháng) với hợp đồng theo tháng có rủi ro lớn nhất ( tỷ lệ rời bỏ 51,35%)
- Những khách sử dụng Internet có tỷ lệ rời bỏ cao hơn không dùng có thể do chi phí trung bình bỏ ra hàng tháng cao hơn nên dễ phát sinh rời bỏ nếu cảm nhận giá trị chưa tương xứng
- Khách dùng Online Security, Tech Support có tỷ lệ rời bỏ thấp hơn ở mọi nhóm thời gian gắn bó. Đáng chú ý, khách dùng những dịch vụ giải trí lại có tỷ lệ rời bỏ cao hơn không dùng.
## Tài liệu
- [Báo cáo phân tích](Report.pdf)
- [Dashboard (PDF)](ChurnDashboard.pdf)
- [Mã SQL làm sạch dữ liệu](ChurnSQL.sql)
- [File Power BI](ChurnDashboard.pbix)
- <img width="897" height="502" alt="image" src="https://github.com/user-attachments/assets/395db244-fc88-465f-83a3-7498c2c9c8c1" />
- <img width="886" height="502" alt="image" src="https://github.com/user-attachments/assets/45d1c2a4-dc6e-4cf1-8113-cd973f08a3ba" />


