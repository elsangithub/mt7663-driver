[English](README.md) | [Bahasa Indonesia](README.id.md)

# Koleksi Device Tree (DTB) FiberHome HG680-FJ

Direktori ini berisi 7 varian file Device Tree Blob (`.dtb`) untuk FiberHome HG680-FJ (Amlogic S905X2 / G12A) di Armbian Ophub:

---

## 📊 Tabel Perbandingan Varian DTB

| File | Target Kernel | Kecepatan MicroSD | Deteksi Kartu | Clock Wi-Fi SDIO 32kHz | Keterangan & Rekomendasi |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`meson-g12a-hg680-fj-ori.dtb`** | Linux 6.x | 104 MHz (SDR104) | GPIO (`cd-gpios`) | `amlogic,meson-g12-pwm-v2` | Asli bawaan Ophub. Rentan tak terdeteksi pada kartu MicroSD tertentu. |
| **`meson-g12a-hg680-fj-fixed.dtb`** | Linux 6.x | 50 MHz | `non-removable` | `amlogic,meson-g12-pwm-v2` | Patch stabilitas MicroSD. Sangat stabil untuk booting dari kartu TF pada Kernel 6.x. |
| **`meson-g12a-hg680-fj-uni.dtb`** | **Linux 5.10 & 6.x** | 50 MHz | `non-removable` | **Universal** (`meson-g12a-ee-pwm` + `meson-g12-pwm-v2`) | **Sangat direkomendasikan!** Stabil untuk MicroSD dan mendukung Wi-Fi di Kernel 5.10 LTS maupun Kernel 6.x. |

### Varian Adaptive (`V10-A`, `V10-B`, `V11-A`, `V12-B`)

Keempat varian Adaptive ini ditujukan khusus untuk unit FiberHome HG680-FJ (Amlogic S905X2 / G12A) yang membutuhkan stabilitas eMMC, USB 3.0, dan efisiensi termal:
- **eMMC Aman `52 MHz` SDR (`mmc@ffe07000`)**: Menghapus mode `mmc-hs200-1_8v` dan `mmc-ddr-1_8v`, mengunci eMMC di **52 MHz High-Speed SDR murni** untuk mencegah kegagalan `switch to bus width 8 ddr failed` (error `-84`), gagal boot, maupun I/O error saat instalasi sistem ke eMMC internal.
- **Basis Hardware Adaptive**: Menyertakan quirk stabilitas USB 3.0 (`snps,dis-u1-entry-quirk` & `snps,dis-u2-entry-quirk`), isolasi Mali GPU (`disabled`) + regulator 0.8V untuk suhu rendah, serta pemetaan LED `net_green`/`net_red` dan SPDIF `GPIOH_4`.

| File | Target Kernel | eMMC | SDIO Wi-Fi (`mmc@ffe03000`) | Keterangan & Rekomendasi |
| :--- | :--- | :--- | :--- | :--- |
| **`meson-g12a-hg680-fj-adaptivev10-A.dtb`** | **Linux 5.10 & 6.x** | 52 MHz SDR | **200 MHz (`SDR104`)**, tanpa `cap-sdio-irq` (polling `ksdioirqd`) | **Aman untuk semua kernel** (`5.10` standar & `6.x`) dengan kecepatan SDIO penuh 200 MHz. |
| **`meson-g12a-hg680-fj-adaptivev10-B.dtb`** | **Linux 5.10 & 6.x** | 52 MHz SDR | **100 MHz (`SDR50`)**, tanpa `cap-sdio-irq` | **Mode konservatif** untuk unit yang sensitif di SDR104 atau jika terjadi CRC/jitter di 200 MHz (kecepatan Wi-Fi ~50% dari SDR104). |
| **`meson-g12a-hg680-fj-adaptivev11-A.dtb`** | **Linux 6.x** *(atau 5.10 ber-patch)* | 52 MHz SDR | **200 MHz (`SDR104`)** + **`cap-sdio-irq`** (HW SDIO IRQ) | **Latensi & throughput terbaik** (tanpa polling `ksdioirqd`). Langsung jalan di Kernel `6.x`. **Peringatan Kernel `5.10`**: `meson-gx-mmc` standar `5.10` belum mendukung `->enable_sdio_irq()` (`error -22`, `wlan0` tidak muncul) kecuali kernel sudah di-patch `meson_mmc_enable_sdio_irq`. |
| **`meson-g12a-hg680-fj-adaptivev12-B.dtb`** | **Linux 6.x** *(atau 5.10 ber-patch)* | 52 MHz SDR | **200 MHz (`SDR104`)** + **`cap-sdio-irq`** (HW SDIO IRQ) | Berbasis `V11-A`, ditambah **perbaikan overlap `reserved-memory` `secmon`** (`secmon@5000000` 3 MiB + `secmon@5300000` 45 MiB) untuk menghilangkan peringatan `OVERLAP DETECTED!` saat boot, serta **`snps,dis_u3_susphy_quirk`** pada `usb@ff500000` untuk stabilitas USB 3.0. Syarat Kernel `5.10` `cap-sdio-irq` sama dengan `V11-A`. |

---

## 🔑 Nilai Hash SHA256

```text
8a55a85bc3676fc350cc09418d4945e516f53a172a6130a9339d556a71e8ec4a  meson-g12a-hg680-fj-ori.dtb
5689deafc728165fd9549e1880c2981fab943574037928e24815c9b42ffaec57  meson-g12a-hg680-fj-fixed.dtb
1af098f3f49f1adbe19b686921ee16a75e2301ca542324efc7a33ba24d2ba166  meson-g12a-hg680-fj-uni.dtb
6b9102e750b4f718ef429afcc7a1434dc8099acab090fe4c0325755580d5d93d  meson-g12a-hg680-fj-adaptivev10-A.dtb
9c02bfa60f2258e51b1af70b362e75de9dd18fcf0bc5427fe62c83bbf712aef9  meson-g12a-hg680-fj-adaptivev10-B.dtb
956ff524e87fa4047eaf6a903957dca2de530df7a8043003c8ed7155a9002801  meson-g12a-hg680-fj-adaptivev11-A.dtb
ab5aec28f618891cef8743709b228ca8af97332f8ea37622885c58f1ffbc1bc8  meson-g12a-hg680-fj-adaptivev12-B.dtb
```

---

## 📖 Panduan Penggunaan

Pilih salah satu file DTB yang Anda inginkan, lalu salin ke direktori boot:

```bash
# Contoh menggunakan DTB Universal (direkomendasikan):
sudo cp dtbfix/meson-g12a-hg680-fj-uni.dtb /boot/dtb/amlogic/

# Edit konfigurasi boot uEnv.txt:
sudo nano /boot/uEnv.txt
# Ubah baris FDT menjadi:
# FDT=/dtb/amlogic/meson-g12a-hg680-fj-uni.dtb

sudo reboot
```
