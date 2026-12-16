-- =====================================================================
-- HighTech-Agriculture — Supabase schema
-- Chạy toàn bộ file này trong Supabase Dashboard → SQL Editor → Run
-- =====================================================================

-- 1. BÀI VIẾT (Tin Tức & Tạp Chí)
create table if not exists public.articles (
  id          bigint generated always as identity primary key,
  title       text not null,
  category    text not null check (category in ('edge','uav','ugv')),
  summary     text,
  content     text not null,
  author      text default 'Ban biên tập',
  created_at  timestamptz default now()
);

-- 2. SẢN PHẨM & DỊCH VỤ
create table if not exists public.products (
  id           bigint generated always as identity primary key,
  name         text not null,
  category     text not null check (category in ('drone','robot','sensor','service')),
  price        numeric(14,0) not null check (price >= 0),
  unit         text not null default 'chiếc',
  description  text,
  stock        int default 0,
  created_at   timestamptz default now()
);

-- 3. ĐƠN HÀNG
create table if not exists public.orders (
  id             uuid primary key,
  user_id        uuid references auth.users(id) on delete set null,
  customer_name  text not null,
  phone          text not null,
  address        text not null,
  note           text,
  total          numeric(14,0) not null,
  status         text not null default 'pending' check (status in ('pending','confirmed','done','cancelled')),
  created_at     timestamptz default now()
);

-- 4. CHI TIẾT ĐƠN HÀNG
create table if not exists public.order_items (
  id            bigint generated always as identity primary key,
  order_id      uuid not null references public.orders(id) on delete cascade,
  product_id    bigint references public.products(id),
  product_name  text not null,
  price         numeric(14,0) not null,
  quantity      int not null check (quantity > 0)
);

-- 5. BÀI ĐĂNG CỘNG ĐỒNG
create table if not exists public.posts (
  id           bigint generated always as identity primary key,
  user_id      uuid not null references auth.users(id) on delete cascade,
  author_name  text not null,
  title        text not null,
  content      text not null,
  created_at   timestamptz default now()
);

-- =====================================================================
-- ROW LEVEL SECURITY (phân quyền)
-- =====================================================================
alter table public.articles    enable row level security;
alter table public.products    enable row level security;
alter table public.orders      enable row level security;
alter table public.order_items enable row level security;
alter table public.posts       enable row level security;

-- Ai cũng đọc được bài viết, sản phẩm, bài cộng đồng
create policy "public read articles" on public.articles for select using (true);
create policy "public read products" on public.products for select using (true);
create policy "public read posts"    on public.posts    for select using (true);

-- Khách (kể cả chưa đăng nhập) được tạo đơn hàng, nhưng không đọc được đơn của người khác
create policy "anyone create order" on public.orders
  for insert with check (user_id is null or user_id = auth.uid());
create policy "anyone create order items" on public.order_items
  for insert with check (true);
create policy "owner read orders" on public.orders
  for select using (auth.uid() is not null and user_id = auth.uid());

-- Chỉ người đã đăng nhập mới được đăng bài, và chỉ đăng dưới tên mình
create policy "auth create post" on public.posts
  for insert to authenticated with check (user_id = auth.uid());
create policy "owner delete post" on public.posts
  for delete to authenticated using (user_id = auth.uid());

-- =====================================================================
-- DỮ LIỆU MẪU
-- =====================================================================
insert into public.articles (title, category, summary, content, created_at) values
('Edge AI: Bộ não tại ruộng — xử lý ảnh sâu bệnh ngay trên thiết bị', 'edge',
 'Thay vì gửi ảnh lên cloud, các mô-đun như Jetson hay Raspberry Pi 5 chạy mô hình YOLO trực tiếp tại đồng ruộng.',
 E'Edge AI là xu hướng đưa việc suy luận mô hình học sâu xuống ngay thiết bị đầu cuối thay vì phụ thuộc vào máy chủ đám mây. Ở vùng nông thôn, nơi kết nối 4G chập chờn, đây là lợi thế quyết định.\n\nCác mô hình nhận diện như YOLOv8 bản nhỏ (n/s) sau khi lượng tử hóa có thể đạt 15–30 FPS trên phần cứng giá rẻ. Kết hợp kỹ thuật cắt ảnh (slicing) như SAHI giúp phát hiện các vết bệnh rất nhỏ trên lá mà ảnh toàn cảnh bỏ sót.\n\nThách thức còn lại là năng lượng và độ bền thiết bị ngoài trời: tấm pin mặt trời, vỏ chống nước IP65 và cơ chế ngủ đông khi không có ánh sáng là ba yếu tố cần tính đến khi triển khai.',
 '2026-12-10'),
('UAV khảo sát sâu bệnh: Bản đồ đa phổ thay cho đôi mắt người', 'uav',
 'Drone gắn camera đa phổ quét 50 ha trong một buổi sáng, phát hiện vùng cây suy yếu trước khi mắt thường thấy được.',
 E'Chỉ số NDVI tính từ dải cận hồng ngoại và đỏ cho biết mức độ quang hợp của tán lá. Vùng có NDVI giảm bất thường thường là dấu hiệu sớm của sâu bệnh, thiếu nước hoặc thiếu dinh dưỡng.\n\nMột quy trình khảo sát điển hình gồm: lập kế hoạch bay tự động theo lưới, chụp ảnh chồng phủ 70–80%, ghép ảnh trực giao (orthomosaic) và xuất bản đồ phân vùng xử lý.\n\nBản đồ này có thể nạp thẳng vào drone phun thuốc để phun theo biến lượng, giảm 20–40% lượng thuốc bảo vệ thực vật so với phun đại trà.',
 '2026-12-08'),
('Robot mặt đất UGV: Từ vận chuyển nông sản đến làm cỏ tự động', 'ugv',
 'Robot bánh xích tự hành theo luống, dùng LiDAR và GPS-RTK để định vị chính xác đến từng centimet.',
 E'UGV (Unmanned Ground Vehicle) trong nông nghiệp đảm nhận những việc nặng nhọc và lặp lại: chở thùng nông sản, kéo xe phun, làm cỏ cơ học giữa các luống.\n\nNền tảng phần mềm phổ biến là ROS2 với bộ Nav2 cho lập kế hoạch đường đi. GPS-RTK cho sai số 1–2 cm ngoài trời thoáng, còn trong nhà kính thì robot dựa vào LiDAR và odometry.\n\nVới trang trại vừa và nhỏ ở Việt Nam, mô hình thuê robot theo mùa vụ đang hấp dẫn hơn mua đứt nhờ giảm chi phí đầu tư ban đầu.',
 '2026-12-05'),
('IoT nhà kính: Trạm cảm biến và tưới tiêu tự động bằng dữ liệu', 'edge',
 'Cảm biến độ ẩm đất, nhiệt độ, EC và pH gửi dữ liệu mỗi 5 phút, hệ thống tự quyết định thời điểm tưới.',
 E'Một trạm cảm biến nhà kính cơ bản đo nhiệt độ – độ ẩm không khí, độ ẩm đất, cường độ ánh sáng, EC và pH dung dịch dinh dưỡng.\n\nDữ liệu được truyền qua LoRa hoặc Wi-Fi về gateway, sau đó lên dashboard. Các ngưỡng cài đặt sẵn sẽ kích hoạt van tưới, quạt hoặc lưới cắt nắng.\n\nĐiểm quan trọng là hiệu chuẩn cảm biến định kỳ: cảm biến EC và pH trôi giá trị khá nhanh nếu không được vệ sinh và hiệu chuẩn mỗi 2–4 tuần.',
 '2026-12-01');

insert into public.products (name, category, price, unit, description, stock) values
('AgriDrone X8 — Drone phun thuốc 30L', 'drone', 185000000, 'chiếc', 'Bình chứa 30 lít, phun 10 ha/giờ, radar tránh vật cản, bay tự động theo bản đồ.', 5),
('ScoutCam M3 — Drone khảo sát đa phổ', 'drone', 96000000, 'chiếc', 'Camera 5 dải phổ, xuất bản đồ NDVI, thời gian bay 42 phút.', 8),
('FarmMule T200 — Robot vận chuyển bánh xích', 'robot', 72000000, 'chiếc', 'Tải trọng 200 kg, tự bám theo người hoặc đi theo tuyến GPS-RTK, pin 8 giờ.', 4),
('WeedBot R1 — Robot làm cỏ cơ học', 'robot', 128000000, 'chiếc', 'Nhận diện cỏ bằng camera AI, nhổ cỏ không dùng hóa chất, phù hợp rau hữu cơ.', 2),
('GreenSense S5 — Trạm cảm biến 6 chỉ số', 'sensor', 12500000, 'trạm', 'Đo nhiệt độ, độ ẩm, độ ẩm đất, ánh sáng, EC, pH; truyền LoRa, pin mặt trời.', 30),
('AquaValve V2 — Bộ điều khiển tưới thông minh', 'sensor', 6800000, 'bộ', '4 kênh van, lập lịch theo dữ liệu cảm biến, điều khiển qua điện thoại.', 25),
('Gói khảo sát sâu bệnh bằng drone', 'service', 350000, 'ha/lần', 'Bay khảo sát đa phổ, bàn giao bản đồ NDVI và báo cáo khuyến nghị trong 48 giờ.', 999),
('Thuê robot vận chuyển theo mùa vụ', 'service', 4500000, 'tháng', 'Bao gồm vận chuyển, lắp đặt, đào tạo vận hành và bảo trì trong thời gian thuê.', 999);
