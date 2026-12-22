[English](README.md) | [Bahasa Indonesia](README.id.md)

# FiberHome HG680-FJ Device Tree (DTB) Collection

This directory contains 7 Device Tree Blob (`.dtb`) variants for FiberHome HG680-FJ (Amlogic S905X2 / G12A) running Armbian Ophub:

---

## 📊 DTB Variant Comparison Table

| File | Target Kernel | MicroSD Clock | Card Detect | SDIO Wi-Fi 32kHz Clock | Notes & Recommendation |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`meson-g12a-hg680-fj-ori.dtb`** | Linux 6.x | 104 MHz (SDR104) | GPIO (`cd-gpios`) | `amlogic,meson-g12-pwm-v2` | Stock Ophub DTB. Prone to detection failure on certain MicroSD cards. |
| **`meson-g12a-hg680-fj-fixed.dtb`** | Linux 6.x | 50 MHz | `non-removable` | `amlogic,meson-g12-pwm-v2` | MicroSD stability patch. Highly stable for TF card booting on Kernel 6.x. |
| **`meson-g12a-hg680-fj-uni.dtb`** | **Linux 5.10 & 6.x** | 50 MHz | `non-removable` | **Universal** (`meson-g12a-ee-pwm` + `meson-g12-pwm-v2`) | **Highly recommended!** Stable MicroSD timing and enables Wi-Fi on both Kernel 5.10 LTS and Kernel 6.x. |

### Adaptive Variants (`V10-A`, `V10-B`, `V11-A`, `V12-B`)

These four Adaptive variants are tailored for FiberHome HG680-FJ units requiring eMMC stability, USB 3.0 reliability, and lower SoC temperatures:
- **Safe eMMC `52 MHz` SDR (`mmc@ffe07000`)**: Removes `mmc-hs200-1_8v` and `mmc-ddr-1_8v`, locking internal eMMC to pure **52 MHz High-Speed SDR** to prevent `switch to bus width 8 ddr failed` (error `-84`), boot failures, and I/O errors during eMMC installation.
- **Adaptive Hardware Base**: Includes USB 3.0 U1/U2 stability quirks (`snps,dis-u1-entry-quirk` & `snps,dis-u2-entry-quirk`), Mali GPU & 0.8V regulator isolation (`disabled`) for cooler operation, plus `net_green`/`net_red` LEDs and `GPIOH_4` SPDIF mapping.

| File | Target Kernel | eMMC | SDIO Wi-Fi (`mmc@ffe03000`) | Notes & Recommendation |
| :--- | :--- | :--- | :--- | :--- |
| **`meson-g12a-hg680-fj-adaptivev10-A.dtb`** | **Linux 5.10 & 6.x** | 52 MHz SDR | **200 MHz (`SDR104`)**, no `cap-sdio-irq` (`ksdioirqd` polling) | **Safe for all kernels** (stock `5.10` & `6.x`) at full 200 MHz SDIO speed. |
| **`meson-g12a-hg680-fj-adaptivev10-B.dtb`** | **Linux 5.10 & 6.x** | 52 MHz SDR | **100 MHz (`SDR50`)**, no `cap-sdio-irq` | **Conservative mode** for boards sensitive to SDR104 timing or CRC/jitter at 200 MHz (~50% of SDR104 Wi-Fi speed). |
| **`meson-g12a-hg680-fj-adaptivev11-A.dtb`** | **Linux 6.x** *(or patched 5.10)* | 52 MHz SDR | **200 MHz (`SDR104`)** + **`cap-sdio-irq`** (HW SDIO IRQ) | **Lowest latency & best throughput** (eliminates `ksdioirqd` polling). Works out-of-the-box on Kernel `6.x`. **Kernel `5.10` Warning**: stock `5.10` `meson-gx-mmc` lacks `->enable_sdio_irq()` (`error -22`, `wlan0` missing) unless patched with `meson_mmc_enable_sdio_irq`. |
| **`meson-g12a-hg680-fj-adaptivev12-B.dtb`** | **Linux 6.x** *(or patched 5.10)* | 52 MHz SDR | **200 MHz (`SDR104`)** + **`cap-sdio-irq`** (HW SDIO IRQ) | Based on `V11-A`, adds **non-overlapping `secmon` reserved-memory fix** (`secmon@5000000` 3 MiB + `secmon@5300000` 45 MiB) to eliminate `OVERLAP DETECTED!` boot warnings, and adds **`snps,dis_u3_susphy_quirk`** on `usb@ff500000` for USB 3.0 stability. Same Kernel `5.10` `cap-sdio-irq` requirement as `V11-A`. |

---

## 🔑 SHA256 Checksums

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

## 📖 Usage Guide

Select your preferred DTB file and copy it to your boot partition:

```bash
# Example using Universal DTB (recommended):
sudo cp dtbfix/meson-g12a-hg680-fj-uni.dtb /boot/dtb/amlogic/

# Edit your boot environment file uEnv.txt:
sudo nano /boot/uEnv.txt
# Update the FDT line to:
# FDT=/dtb/amlogic/meson-g12a-hg680-fj-uni.dtb

sudo reboot
```
