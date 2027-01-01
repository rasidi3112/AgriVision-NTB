# Perubahan

## 2.2.0 — 1 Januari 2027

- Tampilan baru: satu warna hijau, kuning gabah untuk aksi utama, dan merah hanya untuk bahaya.
  Gradien, bayangan, dan emoji dihapus.
- Ikon garis untuk sepuluh tanaman, dan strip motif tenun di beranda.
- Mode gelap diperbaiki di layar utama. Sebelumnya banyak teks dan kartu tidak terbaca.
- Aplikasi memakai huruf bawaan HP. Sebelumnya huruf diunduh saat aplikasi dibuka.
- Isi layar langsung tampil, tanpa animasi pembuka.

## 2.1.2 — 25 Desember 2026

- Bulir padi yang matang tidak lagi dihitung sebagai gejala. Keparahan hanya diukur dari foto daun
  dari dekat.
- Aplikasi menunggu dan mencoba lagi saat batas per menit Groq tercapai.

## 2.1.1 — 25 Desember 2026

- Jawaban konsultasi memakai ensiklopedia aplikasi sebagai rujukan, tanpa angka dosis atau nama
  varietas karangan.
- Tanda Markdown tidak lagi muncul di chat atau dibacakan oleh fitur suara.

## 2.1.0 — 25 Desember 2026

- Diagnosis foto dan konsultasi memakai Groq dengan satu API key, menggantikan Azure.
- API key Groq diisi di menu Profil, jadi AI berjalan langsung dari HP tanpa server.
- Diagnosis hanya memilih dari penyakit tanaman yang di-scan, dan boleh menjawab "tidak tahu".
- Keyakinan ditampilkan sebagai Rendah, Sedang, atau Tinggi, bukan persentase.
- Lokasi di dalam foto dibuang sebelum foto dikirim.
- Backend dapat dipasang di Render lewat `render.yaml`.
- APK rilis dapat ditandatangani dengan kunci sendiri.

## 2.0.0 — 25 Desember 2026

Proyek yang sebelumnya diikutkan Microsoft Imagine Cup 2026 dilanjutkan sebagai AgriVision NTB.

### Diperbaiki

- Scan yang gagal dianalisis tidak lagi ditampilkan sebagai "Tanaman Sehat".
- Keparahan diukur dari foto. Sebelumnya angkanya sama dengan keyakinan model, sehingga daun yang
  jelas sehat bisa bertingkat "kritis".
- Kode wilayah BMKG untuk 81 dari 117 kecamatan salah, sehingga cuacanya milik kecamatan lain.
- Alamat prakiraan BMKG diperbarui, dan "Cerah Berawan" tidak lagi dibaca sebagai "Cerah".
- Jadwal perawatan gagal tersimpan karena kolom database tidak ada, dan gagal dibaca kembali.
- Jadwal yang terlewat hilang setelah aplikasi dibuka ulang.
- Data lahan yang disimpan tidak pernah tampil karena tertutup data contoh.
- Kemajuan lencana terhapus ketika scan dilakukan sebelum membuka Profil.
- Persentase pada PDF dan teks bagikan 100 kali terlalu besar.
- Pengingat tidak selalu bisa dibatalkan setelah aplikasi dibuka ulang.
- Scan tanpa GPS tidak lagi dicatat di Mataram.
- Aplikasi dapat dibangun dari repositori baru tanpa berkas `.env`.
- Tata letak yang terpotong di layar kecil.

### Ditambahkan

- Backend: klasifikasi, konsultasi, laporan anonim, dan area wabah, dengan tes dan Dockerfile.
- Diagnosis ulang otomatis untuk scan yang dibuat saat offline.
- Pengukuran keparahan di HP, tanpa internet.
- Peringatan lahan dari prakiraan BMKG untuk kecamatan petani.
- Hari terbaik untuk menyemprot, dan prakiraan tersimpan untuk saat offline.
- Kalkulator pupuk dan larutan semprot.
- Pencarian penyakit, tanaman, dan pestisida.
- Catatan kegiatan dan biaya lahan.
- Jadwal berulang dan penghapusan jadwal.
- Jawaban konsultasi dari ensiklopedia saat server tidak tersedia.
- Mode gelap yang tersimpan, dan pilihan kecamatan saat mendaftar.
- CI untuk aplikasi, Android, dan backend.

### Diubah

- Kunci Azure pindah dari aplikasi ke backend.
- Peta wabah, peringatan, dan prediksi memakai data nyata. Data contohnya dihapus.
- Laporan ke peta wabah hanya dikirim bila petani mengizinkan.
- Toko pertanian ditandai sebagai contoh, tanpa nomor telepon dan rating rekaan.

## 1.0.0 — 7 Januari 2026

Versi pertama untuk Microsoft Imagine Cup 2026.
