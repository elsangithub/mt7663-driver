# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.18] - 2026-12-27

### Fixed
- **Self-Managed `country 99` Regulatory Domain without `TxPwrLimit_MT76x3.dat` (`mgmt/rlm_domain.c`, `os/linux/gl_cfg80211.c`)**:
  - Decoupled `default_regdom_ww` (`alpha2 = "99"`, `20 dBm` max EIRP via `REG_RULE_LIGHT`, DFS preserved on channels `52–64` and `100–144`), `rlmDomainGetLocalDefaultRegd()`, and `REGULATORY_CUSTOM_REG` / `wiphy_apply_custom_regulatory()` from `CFG_SUPPORT_SINGLE_SKU_LOCAL_DB`.
  - Unlocks 5 GHz non-DFS channels (`36–48` and `149–165`, including secondary `5805 MHz` / Ch `161`) without `(no IR)` restrictions so `ap0` operates at `HT40+`/`VHT80` with no userspace `country_code` or `rtnl_lock` deadlock risk, while keeping `CFG_SUPPORT_SINGLE_SKU_LOCAL_DB=0` (`TxPwrLimit_MT76x3.dat` disabled).
- **Linux `6.17+` / `6.18.71-ophub` / `7.x` `cfg80211_ops` & `proc_ops` ABI Alignment (`os/linux/include/gl_os.h`, `os/linux/include/gl_cfg80211.h`, `os/linux/gl_cfg80211.c`, `os/linux/gl_proc.c`, `os/linux/gl_kal.c`, `Makefile`)**:
  - Added centralized `MTK_CFG80211_NEW_OPS` feature macro in `gl_os.h` (auto-enabled for `CFG80211_VERSION_CODE >= KERNEL_VERSION(6, 17, 0)`, manually overridable for backported kernels).
  - Updated all 17 unify `mtk_cfg_*` wrappers (`add_key`, `get_key`, `del_key`, `set_default_mgmt_key`, `get_station`, `change_station`, `add_station`, `tdls_mgmt`, `del_station`, `remain_on_channel`, `mgmt_tx`, `start_radar_detection`, `change_beacon`, `set_wiphy_params`, `set_bitrate_mask`, `set_txpower`, `get_txpower`) to match `wireless_dev *`, `enum nl80211_key_type`, by-value `u64 cookie`, `cfg80211_ap_update *`, `radio_idx`, and `link_id` signatures while preserving the legacy `#else` path for `<= 6.12`.
  - Preserved kernel-supplied `u64 cookie` inside STA/P2P `remain_on_channel` and `mgmt_tx` helpers (`os/linux/gl_cfg80211.c`, `os/linux/gl_p2p_cfg80211.c`) under `MTK_CFG80211_NEW_OPS` instead of overwriting it with the driver's internal counter.
  - Migrated all `file_operations` tables in `gl_proc.c` (14 tables) and `gl_kal.c` (`rMetProcCtrlFops`, `rMetProcPortFops`) to `struct proc_ops` under `LINUX_VERSION_CODE >= KERNEL_VERSION(5, 6, 0)`.
  - Removed `-Wno-incompatible-pointer-types` from `Makefile` so future kernel API mismatches fail loudly at compile time instead of causing silent runtime ABI corruption.
- **Linux `7.2+` String API & `fb_notifier` Guard (`common/wlan_lib.c`, `os/linux/gl_wext.c`, `os/linux/gl_kal.c`)**:
  - Replaced all 7 `strncpy()` calls with bounds-safe `memcpy(..., min_t(...))` in `wlan_lib.c` and `strscpy()` in `gl_wext.c`.
  - Guarded `wlan_fb_notifier_callback()`, `fb_register_client()`, and `fb_unregister_client()` in `gl_kal.c` with `#ifdef FB_EVENT_BLANK` (eliminating `-Wunused-function` on `6.18+`).
- **Multi-LTS Kernel Guard Alignment (`os/linux/include/gl_cfg80211.h`, `os/linux/gl_cfg80211.c`, `os/linux/gl_kal.c`, `mgmt/p2p_func.c`)**:
  - Restored missing `mtk_cfg_tdls_mgmt` / `mtk_cfg_mgmt_tx` prototype lines on legacy `#elif` branches.
  - Aligned exact version thresholds verified against `ophub/kernel` headers (`5.10.276`, `5.15.227`, `6.1.196`, `6.6.166`, `6.12.123`, `6.18.71`): `tdls_mgmt` & `set_bitrate_mask` (`>= 6.0`), `cfg80211_ch_switch_notify` (`>= 6.9` 3-arg, `>= 6.3` 4-arg, `>= 5.19.2` 3-arg, `< 5.19.2` 2-arg), `change_beacon` (`>= 6.7`), `start_radar_detection` (`>= 6.12`), and `cfg80211_roam_info.links` (`>= 6.0`, fixing `5.15.227`).
- **RSN Timer Signature & Compiler Warning Cleanup (`mgmt/rsn.c`, `include/debug.h`, `os/linux/include/gl_kal.h`, `os/linux/gl_vendor.c`, `os/linux/gl_wext_priv.c`)**:
  - Updated `rsnApStartSaQueryTimer()` to match `PFN_MGMT_TIMEOUT_FUNC` (`ADAPTER *, unsigned long`) and removed the unsafe function-pointer cast (`-Wcast-function-type`).
  - Converted empty no-op macros (`ASSERT*` when `BUILD_QA_DBG=0`, `KAL_WAKE_*` when `CFG_ENABLE_WAKE_LOCK=0`) to `do {} while (0)` (`-Wempty-body`).
  - Added `#undef STR` before local macro definition in `gl_vendor.c` and copied `pcCommand` into `acCmdCopy[64]` before `snprintf()` in `gl_wext_priv.c` (`-Wrestrict`).

### Changed
- **DKMS Parallel Build Cap (`dkms.conf`)**:
  - Changed `MAKE[0]` from `-j$(nproc)` to `-j3` to reduce peak load and USB/power stress on ARM STBs during kernel module builds.

## [1.0.17] - 2026-12-13

### Fixed
- **Universal Armbian Image Coexistence with `mt7668-dkms` (`debian/postinst`, `debian/prerm`, `system/`)**:
  - Removed static `system/etc/modules-load.d/wlan_mt7663_sdio.conf` from the package and added `rm -f /etc/modules-load.d/wlan_mt7663_sdio.conf` cleanup in `postinst` and `prerm`, relying on `depmod -a` + `MODULE_DEVICE_TABLE(sdio, mtk_sdio_ids)` (`0x037a:0x7603`) for hardware-triggered loading via `udev`.
  - Removed live SDIO handoff (`modprobe`, `ip link set wlan0 up`, `systemctl --now`, and unfiltered `udevadm trigger`) from `debian/postinst`; services are enabled for clean reboot initialization, while `sysctl` and `mt7663-irq-tune.sh` run immediately only if `wlan_mt7663_sdio` is already loaded.
  - Added `*mt7663*` driver ownership guard in `system/usr/lib/udev/mt7663-irq-tune.sh` so `wlan*` events from other drivers (e.g. `wlan_mt7668`) exit immediately without modifying IRQ/RPS/XPS.
  - Updated `system/usr/sbin/mt7663-network-tune.sh` (`get_mt7663_interfaces`) to apply `TCPMSS` rules exclusively to interfaces bound to `*mt7663*`.
- **Linux 6.18+ `FB_EVENT_BLANK` Build Compatibility (`os/linux/gl_kal.c`)**:
  - Guarded `wlan_fb_notifier_callback` with `#ifdef FB_EVENT_BLANK` (returning `0` when absent) instead of relying on the removed macro, restoring clean DKMS compilation on Linux `6.18+` without affecting `5.10`/`6.12`.

## [1.0.16] - 2026-12-03

### Changed
- **4-Core `CPU1` User-Space Isolation (`os/linux/gl_kal.c`, `system/usr/lib/udev/mt7663-irq-tune.sh`)**:
  - Added shared `kalSetDriverThreadAffinity()` helper in `gl_kal.c` for `hif_thread`, `rx_thread`, and `main_thread` to clear `CPU0` and (when `num_online_cpus() >= 4`) `CPU1`, confining driver RT threads to `CPU2–3`.
  - Updated `mt7663-irq-tune.sh` on `> 2`-core systems to keep SDIO IRQ on `CPU2`, route `NET_RX` RPS exclusively to the last core (`0x8` / `CPU3`) with `rps_flow_cnt = 0` (preventing RFS from pulling `NET_RX` softirqs back to `CPU1`), and steer `tx-0..3` `xps_cpus` to `CPU2–3`.

## [1.0.15] - 2026-12-03

### Fixed
- **PSE Page-Based TX Accounting & `WASR_TX1_OVER_FLOW` / `wsys_i #581` Root Fix (`os/linux/hif/sdio/hal_api.c`, `include/hif.h`, `nic/nic.c`)**:
  - Restored `halTxGetPageCountPSE` in `halTxGetPageCount` (undoing the fixed `return 1` overcount) and set `HIF_TX_BUFF_COUNT_TC1 = 167` with `HIF_IST_LOOP_COUNT = 128`, eliminating PSE TX FIFO exhaustion and firmware `Assert at "wsys_i" #581` under sustained TX bursts.
  - Un-silenced `WASR_TX1_OVER_FLOW` diagnostics in `nic/nic.c` and fixed `kalFreeTxMsdu` ordering after `halUpdateTxDonePendingCount` in `sdio.c`.
- **SDIO TX Tail Zero-Padding & Flush Check (`os/linux/hif/sdio/sdio.c`)**:
  - Added `kalSdioZeroPadTxTail()` and `+ HIF_TX_TERMINATOR_LEN` flush alignment in `kalDevWriteData`.
- **Single-SKU Local DB Guard (`Makefile`, `mgmt/rlm_domain.c`, `system/lib/firmware/wifi_mt7661.cfg`)**:
  - Disabled `CFG_SUPPORT_SINGLE_SKU_LOCAL_DB=0`, removed unused `TxPwrLimit_MT76x3.dat`, guarded `rlmDomainSendPwrLimitCmd_V2`, and set `Country 00`.
- **RX Coalescing Buffer & MPDU Limit (`os/linux/hif/sdio/include/hif.h`, `wifi_mt7661.cfg`)**:
  - Raised `HIF_RX_COALESCING_BUFFER_SIZE` to `16384` bytes and set `RxMaxMpduLen 1`.
- **Debian Packaging & Clean Purge (`debian/`)**:
  - Added `debian/preinst` non-fatal `/lib` symlink check, `debian/postrm` for clean `dpkg -P` purge, removed tracked `.o.d` artifacts, and isolated per-branch `build-deb.sh` output under `build/<branch>/`.

### Changed
- **Hardware RX Checksum Offload & Kernel >= 5.9 RT Priority (`include/config.h`, `os/linux/gl_init.c`)**:
  - Set `CFG_RX_FORCE_HOST_CSUM 0` to restore hardware RX checksum offload.
  - Added `sched_set_fifo_low()` for `main_thread`, `hif_thread`, and `rx_thread` on Linux >= 5.9 (`FF 1`, below MMC IRQ `FF 50`).
- **SDIO IRQ/RPS Isolation & Per-Queue XPS (`system/usr/lib/udev/mt7663-irq-tune.sh`)**:
  - Pinned SDIO IRQ to `CPU2`, excluded `CPU2` from `rps_cpus` (`0xa` on 4-core), and enabled per-queue `xps_cpus` across `tx-0..3`.
- **Sysctl Scope Cleanup (`system/etc/sysctl.d/99-mt7663-throughput.conf`)**:
  - Removed OS-owned `net.core.rmem_max` and `net.core.wmem_max`, keeping the 6 driver-specific TCP/RFS/backlog settings.

## [1.0.14] - 2026-11-25

### Fixed
- **IPv4/IPv6 TX Checksum Offload Separation (`os/linux/gl_kal.c`)**:
  - Updated `kalQueryTxChksumOffloadParam` to set `TX_CS_IP_GEN | TX_CS_TCP_UDP_GEN` exclusively for IPv4 (`ETH_P_IP`) packets, and `TX_CS_TCP_UDP_GEN` only for IPv6 (`ETH_P_IPV6`) packets, preventing invalid IPv4 header checksum offload flags on IPv6 TCP/UDP frames.
- **`main_thread` Native SMP CPU Affinity (`os/linux/gl_kal.c`)**:
  - Added `set_cpus_allowed_ptr` off-CPU0 affinity to `main_thread` (matching `hif_thread` and `rx_thread`), isolating outgoing TX packet and TCP ACK processing from CPU 0 contention.
- **Proactive MTU 1408 Black-Hole Mitigation & TCPMSS Clamping (`system/`)**:
  - Updated `99-mt7663-throughput.conf` with `net.ipv4.tcp_mtu_probing = 2` and `net.ipv4.tcp_slow_start_after_idle = 0`.
  - Bundled namespaced `mt7663-network-tune.sh` and `mt7663-network-tune.service` to apply `TCPMSS --clamp-mss-to-pmtu` across both `iptables` (IPv4) and `ip6tables` (IPv6).
- **SDIO RX Single-Frame Window & CMD53 Boundary Alignment (`nic_rx.h`, `hif.h`, `hal_api.c`)**:
  - Limited firmware RX reporting to 1 frame per read (`SDIO_RX_SINGLE_FRAME_LEN_NUM = 1`) via `HAL_CFG_MAX_HIF_RX_LEN_NUM`, preventing multi-packet batches from being split mid-packet across `meson-gx-mmc` `max_req_size = 1536` boundaries.
  - Updated `halRxSDIOAggReceiveRFBs` to read `<= 512` byte exact, `513..1536` byte rounded up to SDIO block size, and `> 1536` byte in `HIF_SDIO_MAX_REQ_SIZE` (`1536`) chunks with buffer-space guard, rate-limited `[rx-chunked]` warning, and `[deagg-err]` diagnostics.
  - Reduced `CFG_SDIO_RX_AGG` `HIF_RX_COALESCING_BUFFER_SIZE` to `4096` bytes for single-frame windows.
- **Host RX Checksum Verification & IST Drain Loop (`config.h`, `gl_kal.c`, `nic.c`, `hif.h`)**:
  - Added `CFG_RX_FORCE_HOST_CSUM` (`1` by default) to force `CHECKSUM_NONE` in `kalUpdateRxCSUMOffloadParam` so host TCP/IP verifies SDIO payloads end-to-end.
  - Removed the `i *= 2` TX-pending IST loop acceleration in `nicProcessIST` and tuned default `HIF_IST_LOOP_COUNT` from `128` to `96` (avoiding firmware assert `wsys_i #581` seen at `128` under sustained traffic).
- **Kernel 5.0+ Timing Macros (`gl_kal.h`)**:
  - Updated `KAL_TIME_INTERVAL_*` for `LINUX_VERSION_CODE >= KERNEL_VERSION(5, 0, 0)` to use `ktime_get_ns()` and `div_u64(..., 1000)` instead of `struct timeval`.

### Changed
- **Low-Latency WebSocket Firmware Profile (`system/lib/firmware/wifi_mt7661.cfg`)**:
  - Disabled A-MSDU TX aggregation (`AmsduInAmpduTx 0`, `VhtAmsduInAmpduTx 0`) to prevent small-frame batching jitter on real-time streams, while retaining high TX queue drain loops (`HifTxLoop 32`, `OsTxLoop 16`) and radio link robustness (`StbcRx 1`, `StaVHTBfee 1`).

## [1.0.13] - 2026-11-24

### Fixed
- **Direct RX Packet Delivery & Elimination of `rx_thread` Starvation (`hal.h` & `nic_rx.c`)**:
  - Enabled `HAL_IS_RX_DIRECT(_prAdapter) TRUE` for SDIO interface architecture.
  - Packets read by `hif_thread` from the SDIO bus are now immediately delivered to the OS network stack via `kalRxIndicateOnePkt` -> `netif_rx()` without intermediate queueing in `rRxQueue`.
  - Eliminates CPU starvation of `rx_thread` caused by high-priority threaded MMC interrupts (`irq/23-ffe03000.mmc` running at `SCHED_FIFO 50`) on modern Linux kernels (Linux 6.12+), preventing packet backlog stalls and WebSocket stream freezes under heavy network load.
- **Host Controller SDIO Capability & DMA Alignment (`hal_api.c`)**:
  - Removed artificial `override u4BufSize -> 4096` in `halGetValidCoalescingBufSize`.
  - Ensures buffer coalescing strictly respects host hardware capabilities (`max_req_size` and `u4RuntimeMaxBuf`), eliminating multi-request split DMA stalls and bus lockups on Amlogic SDIO controllers (`meson-gx-mmc` max_req_size=1536).
- **Zero-Latency Non-Blocking Command Transmission (`sdio.c`)**:
  - Removed artificial `usleep_range(2500, 4000)` delay in `kalDevWriteCmd`.
  - Restores immediate asynchronous return (0 ms latency) for Wi-Fi management and control frames, eliminating latency spikes and preventing real-time stream disconnects.

## [1.0.12] - 2026-11-07

### Fixed
- **Multi-Kernel Compatibility for DFS Radar CAC Event (`cfg80211_cac_event`)**:
  - Corrected preprocessor guard in `os/linux/gl_p2p_kal.c` to `#if KERNEL_VERSION(6, 12, 0) <= CFG80211_VERSION_CODE`.
  - Resolves fatal compilation failure `error: too many arguments to function 'cfg80211_cac_event'` on Linux kernels 6.1 through 6.11 (such as Debian 12 standard 6.1, Linux 6.6 LTS, and Ubuntu 24.04 6.8), while preserving 5-argument MLO signature compatibility for Linux 6.12+.
- **Multi-Driver Coexistence Architecture & System Namespacing (`mt7668` Parity)**:
  - Isolated SDIO bus driver identifier to `.name = "wlan_mt7663_sdio"` in `os/linux/hif/sdio/sdio.c`, eliminating `-EBUSY` bus registration conflicts with other WLAN drivers.
  - Added module active guard (`if lsmod | grep -q "^wlan_mt7663"`) and multi-bus wildcard discovery (`*mmc*` / `*sd*`) to `mt7663-shutdown.service` for deterministic quiesce without interfering with other hardware.
  - Namespaced system tuning files to prevent package collisions: `/usr/lib/udev/mt7663-irq-tune.sh`, `/etc/sysctl.d/99-mt7663-throughput.conf`, and `/etc/udev/rules.d/99-mt7663-performance.rules`.
  - Automated `mt7663-shutdown.service` enablement in `debian/postinst` and cleanup disable in `debian/prerm`.
- **Procfs Root & MET Profiling Namespacing (`/proc/net/wlan_mt7663` & `/proc/net/wlan_mt7663_met`)**:
  - Isolated procfs root directory from generic `"wlan"` to `"wlan_mt7663"` in `os/linux/gl_proc.c` and MET procfs directory to `"wlan_mt7663_met"` in `os/linux/gl_kal.c`.
  - Resolves kernel warning call trace `proc_dir_entry 'net/wlan' already registered` when both `wlan_mt7663` and `wlan_mt7668` kernel modules are loaded simultaneously at boot.

## [1.0.11] - 2026-11-03

### Fixed
- **Universal SDIO Controller Device Matching (`ffe03000*`)**:
  - Updated `mt7663-shutdown.service` to dynamically discover and unbind `/sys/bus/platform/drivers/meson-gx-mmc/ffe03000*` using wildcard matching.
  - Simplified IRQ affinity matching in `wlan-irq-tune.sh` to pattern `/ffe03000/`.
  - Ensures seamless operation across kernel versions and DTB variants regardless of whether the platform bus device is named `ffe03000.mmc` or `ffe03000.sd`.
- **UsrMerge Packaging Compliance (`build-deb.sh`)**:
  - Relocated firmware installation destination from `./lib/firmware/` to `./usr/lib/firmware/` in `build-deb.sh`.
  - Prevents `dpkg -x` extraction from converting `/lib` into a physical directory, which broke the mandatory `/lib -> usr/lib` symlink on modern Debian/Armbian systems and caused fatal `run-init: can't execute '/sbin/init': No such file or directory` kernel panics.
- **Multi-Kernel Compatibility for Station Update (`cfg80211_new_sta` & `cfg80211_del_sta`)**:
  - Corrected kernel version preprocessor guard in `os/linux/gl_p2p_kal.c` to `#if (CFG80211_VERSION_CODE >= KERNEL_VERSION(6, 14, 0))`.
  - Fixes fatal kernel oops and `main_thread` crash when stations associate on Linux 5.10 LTS and 6.12 LTS (`6.12.114-ophub`), while preserving upstream `struct wireless_dev *` signature compatibility for Linux 6.18+.
- **`cfg80211_ops` Callback Signatures (`os/linux/gl_cfg80211.c` & `os/linux/include/gl_cfg80211.h`)**:
  - Restored standard `struct net_device *ndev` parameter type across `add_key`, `get_key`, `del_key`, `set_default_mgmt_key`, `get_station`, `change_station`, `add_station`, and `del_station`.
  - Eliminates bogus pointer dereferencing (`wdev->netdev`) and fixes `errno=11` failures during hostapd station flag updates.
- **WPA2/WPA3 Data-Plane Queue Unlocking (`fgIsTxKeyReady`)**:
  - Explicitly mark station transmission as allowed (`fgIsTxKeyReady = TRUE`) and update station queue record (`qmUpdateStaRec`) upon `NL80211_STA_FLAG_AUTHORIZED` and pairwise key installation in `mtk_cfg_change_station` and `mtk_p2p_cfg80211_add_key`.
  - Resolves client loop where device connected to Wi-Fi but showed "terhubung tanpa internet" due to blocked data queues.
- **Global Station Record Lookup Fallback (`nicEventAddPkeyDone` & `nicRxProcessEventPacket`)**:
  - Added fallback search via `cnmGetAnyStaRecByAddress` to prevent BSS index mismatch on virtual interface `ap0` from dropping key completion events.

## [1.0.10] - 2026-11-03

### Release
- Version alignment release maintaining full parity with v1.0.8 codebase.

## [1.0.8] - 2026-10-31

### Changed
- **Decoupled Architecture (Pure Kernel DKMS Driver)**:
  - Decoupled the WSGI Web UI dashboard, Python runtime files, hotspot daemon, and routing scripts out of `mt7663-dkms` into the standalone companion package: [**`mt7663-router-webui`**](https://github.com/elsangithub/mt7663-router-webui).
  - Reduced `mt7663-dkms` package dependencies strictly to `dkms (>= 2.1.0.0)` and `build-essential`. Zero background daemons, zero external dependencies, and minimal memory footprint.
- **Modular Kernel Parameter (`ap_mode`)**:
  - Added kernel module parameter `ap_mode` via `module_param(ap_mode, int, 0644)` in `os/linux/gl_init.c`:
    - `ap_mode=0` (default): Pure Wi-Fi Client mode (`wlan0` only). Highly stable, lightweight, and ideal for standard desktop/server operations.
    - `ap_mode=1`: Dynamically instantiates the dedicated virtual interface `ap0` alongside `wlan0` for Dual-Band Concurrent (DBDC) SoftAP Hotspot & Repeater operations when paired with `mt7663-router-webui`.

### Added
- **Modern Linux 6.7+ & 6.18+ (Ophub) cfg80211 wdev Compatibility**:
  - Updated `kalP2PGOStationUpdate` in `os/linux/gl_p2p_kal.c` to pass `struct wireless_dev *wdev` to `cfg80211_new_sta()` and `cfg80211_del_sta()` for kernels >= 6.7.0, preventing kernel oops during station association.
- **WPA2/WPA3 Key Handshake Exception Patch (`wlanoidSetAddKey`)**:
  - Adjusted key index bitmask in `common/wlan_oid.c` to permit `IS_AUTHENTICATOR` (`BIT(28)`), eliminating key handshake drops during AP encryption setup.
- **TX1 Overflow Fast-Path Interrupt Recovery**:
  - Added immediate interrupt acknowledgement for `WASR_TX1_OVER_FLOW` in `nic/nic.c`, preventing SDIO bus stalls and dmesg log floods under heavy bidirectional network saturation.
- **State Machine Null-Pointer Guards (`ais_fsm.c`)**:
  - Protected 6 AIS FSM event transitions against null pointer dereference (`prAdapter->prAisBssInfo != NULL`), eliminating kernel panics during rapid interface state transitions.

## [1.0.8-rc4] - 2026-10-31
### Added
- **Pre-Decoupling Turnkey Router Web UI Prototype**:
  - Early monolithic test integrating Python 3 + `bottle.py` Web UI and routing scripts into driver package (subsequently decoupled into standalone `mt7663-router-webui` in rc5).
  - Dynamic dual-interface NAT masquerading and source-based policy routing testing.

## [1.0.8-rc3] - 2026-10-31
### Fixed
- **Hotspot Client Discovery in Status Command**: Enhanced `/usr/sbin/mt7663-hotspot status` to accurately detect, deduplicate, and display connected client stations with their hostname, IP address, MAC, and ARP reachability state by reading active `dnsmasq` DHCP leases and `ip neigh` tables instead of relying on MediaTek's unpopulated `iw dev ap0 station dump`.
- **Automated Release Notes & Native CLI Pipeline**: Transitioned CI/CD release workflow to native GitHub CLI (`gh release create`) with automated changelog extraction directly from `CHANGELOG.md` for seamless atomic release asset publishing.

## [1.0.8-rc1] - 2026-10-30
### Added
- **Dual-Band 5 GHz 802.11ac SoftAP / Hotspot Mode Support (`ap0`)**: Added high-performance Wi-Fi Hotspot mode operating on a dedicated virtual interface (`ap0`) alongside pure Client (`wlan0`) mode without interference or regression.
- **Turnkey Hotspot Utility & Service (`mt7663-hotspot`)**: Integrated hotspot CLI tool (`/usr/sbin/mt7663-hotspot`), systemd service (`mt7663-hotspot.service`), and hostapd configuration template (`/etc/hostapd/hostapd-mt7663.conf`) with automatic IP gateway setup, DHCP Option 26 (MTU 1408), and NAT Masquerade packet routing.
- **NetworkManager AP Isolation (`99-mt7663-unmanaged-ap0.conf`)**: Bundled NetworkManager rule designating `ap0` as unmanaged so NetworkManager leaves AP operations solely to `hostapd` while continuing to manage `wlan0` client mode smoothly.

### Fixed
- **Linux >= 6.7 cfg80211 Association Kernel Oops**: Updated `kalP2PGOStationUpdate` in `os/linux/gl_p2p_kal.c` to pass `struct wireless_dev *wdev` instead of `net_device` to `cfg80211_new_sta()` and `cfg80211_del_sta()`, resolving kernel crashes upon client station association.
- **Amlogic SDIO Buffer Overflow & Firmware Assert (`wsys_i #565`)**: Enforced hardware-safe MTU of 1408 (`mtu = 1408`, `max_mtu = 1408`) across all dynamic AP/P2P interfaces in `gl_p2p_cfg80211.c` and `gl_p2p.c`, preventing Ethernet frame overflow on Amlogic Meson G12A (`max_req_size = 1536`).
- **TX1 Overflow Fast-Path Interrupt Handling**: Added immediate acknowledgement and clearing of `WASR_TX1_OVER_FLOW` in `nic/nic.c` to prevent interrupt storms and maintain stable hardware communication.
- **P2P Station Flag Error (errno=11)**: Updated `mtk_cfg_change_station` in `os/linux/gl_cfg80211.c` to cleanly return success for AP interfaces, eliminating hostapd station flag failure warnings.

## [1.0.7] - 2026-10-29
### Added
- **Full Linux Kernel 5.10 LTS Support**: Expanded native compatibility to include Linux Kernel 5.10 LTS (e.g. `5.10.272-ophub`) on FiberHome HG680-FJ.
