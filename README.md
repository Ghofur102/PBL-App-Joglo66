# pbl_app_joglo66

## DESKRIPSI TIM

Aplikasi mobile dari PBL tim 1 (Putra Zeus) dari kelas 3B TRPL dengan mitra Joglo66 Mini Soccer
Nama Anggota:
- Muhammad Ainul Huda
- Hilmi Zamzami
- Daniel Amrulloh
- Muhamad Abdul Ghofur

## PENGUJIAN OTOMATIS & ANALYZER

Jalankan perintah berikut dari root proyek (`app/PBL-App-Joglo66`) setelah `flutter pub get`:

```bash
flutter analyze
flutter test --dart-define=API_BASE_URL=http://127.0.0.1:8766
```

Parameter `API_BASE_URL` diperlukan agar pengujian auth dan layanan API dengan `MockClient` dapat berjalan tanpa mengakses server produksi/staging. Untuk hasil performance test yang konsisten, jalankan suite tanpa proses build lain yang berjalan bersamaan.
