# TAB-A05-BA1 kernel module configuration
# Matches verified hardware: GKI 6.12.11-4k / vendor_boot trial-23 / vendor_dlkm trial-21

DEVICE_PATH := device/lenovo/a05ba1
MOD_RAMDISK := $(DEVICE_PATH)/prebuilt/vendor_ramdisk
MOD_DLKM := $(DEVICE_PATH)/prebuilt/vendor_dlkm

# Do not strip/sign — modules are pre-signed
BOARD_DO_NOT_STRIP_VENDOR_RAMDISK_MODULES := true
BOARD_DO_NOT_STRIP_VENDOR_MODULES := true

# Installed as /vendor_dlkm/lib/modules/modules.options (next to modules.load).
# Touch drivers probe asynchronously so the FT8205 probe retries don't block modprobe.
BOARD_VENDOR_KERNEL_MODULES_OPTIONS_FILE := $(DEVICE_PATH)/modules.options

# --- vendor_ramdisk: 23 first-stage modules (modules.load order) ---
BOARD_VENDOR_RAMDISK_KERNEL_MODULES := \
    $(MOD_RAMDISK)/cqhci.ko \
    $(MOD_RAMDISK)/mtk-sd.ko \
    $(MOD_RAMDISK)/mt6357-regulator.ko \
    $(MOD_RAMDISK)/mtk-pm-domains.ko \
    $(MOD_RAMDISK)/mtk-eint.ko \
    $(MOD_RAMDISK)/pinctrl-mtk-common.ko \
    $(MOD_RAMDISK)/pinctrl-mt8365.ko \
    $(MOD_RAMDISK)/mtk-infracfg.ko \
    $(MOD_RAMDISK)/irq-mtk-sysirq.ko \
    $(MOD_RAMDISK)/8250_mtk.ko \
    $(MOD_RAMDISK)/mtk_wdt.ko \
    $(MOD_RAMDISK)/mtk-smi.ko \
    $(MOD_RAMDISK)/mtk_iommu.ko \
    $(MOD_RAMDISK)/reset.ko \
    $(MOD_RAMDISK)/clk-gate.ko \
    $(MOD_RAMDISK)/clk-mux.ko \
    $(MOD_RAMDISK)/clk-mtk.ko \
    $(MOD_RAMDISK)/clk-mt8365.ko \
    $(MOD_RAMDISK)/clk-pll.ko \
    $(MOD_RAMDISK)/clk-mt8365-apmixedsys.ko \
    $(MOD_RAMDISK)/clk-mt8365-mm.ko \
    $(MOD_RAMDISK)/mtk-pmic-wrap.ko \
    $(MOD_RAMDISK)/mt6397.ko \
    $(MOD_RAMDISK)/panel-a05ba-wuxga.ko

BOARD_VENDOR_RAMDISK_KERNEL_MODULES_LOAD := $(BOARD_VENDOR_RAMDISK_KERNEL_MODULES)

# --- vendor_dlkm: 95 modules (modules.load order; mt6359-auxadc.ko present but NOT in load list) ---
BOARD_VENDOR_KERNEL_MODULES := \
    $(MOD_DLKM)/mtk-rng.ko \
    $(MOD_DLKM)/reset.ko \
    $(MOD_DLKM)/clk-gate.ko \
    $(MOD_DLKM)/clk-mux.ko \
    $(MOD_DLKM)/clk-mtk.ko \
    $(MOD_DLKM)/clk-pll.ko \
    $(MOD_DLKM)/clk-mt8365-apmixedsys.ko \
    $(MOD_DLKM)/clk-mt8365-apu.ko \
    $(MOD_DLKM)/clk-mt8365-cam.ko \
    $(MOD_DLKM)/clk-mt8365-mfg.ko \
    $(MOD_DLKM)/clk-mt8365-vdec.ko \
    $(MOD_DLKM)/clk-mt8365-venc.ko \
    $(MOD_DLKM)/clk-mt8365.ko \
    $(MOD_DLKM)/mediatek-cpufreq.ko \
    $(MOD_DLKM)/mali_kbase.ko \
    $(MOD_DLKM)/mali_mt8183_corex.ko \
    $(MOD_DLKM)/drm_display_helper.ko \
    $(MOD_DLKM)/mtk-cmdq-mailbox.ko \
    $(MOD_DLKM)/mtk-cmdq-helper.ko \
    $(MOD_DLKM)/mtk-mmsys.ko \
    $(MOD_DLKM)/mtk-mutex.ko \
    $(MOD_DLKM)/mediatek-drm.ko \
    $(MOD_DLKM)/panel-a05ba-wuxga.ko \
    $(MOD_DLKM)/i2c-algo-bit.ko \
    $(MOD_DLKM)/i2c-gpio.ko \
    $(MOD_DLKM)/i2c-mt65xx.ko \
    $(MOD_DLKM)/mtk-pmic-keys.ko \
    $(MOD_DLKM)/focaltech-ft8205.ko \
    $(MOD_DLKM)/novatek-nt36xxx.ko \
    $(MOD_DLKM)/mtk_iommu.ko \
    $(MOD_DLKM)/irq-mtk-sysirq.ko \
    $(MOD_DLKM)/mtk-smi.ko \
    $(MOD_DLKM)/mt6397.ko \
    $(MOD_DLKM)/cqhci.ko \
    $(MOD_DLKM)/mtk-sd.ko \
    $(MOD_DLKM)/phy-mtk-mipi-dsi-drv.ko \
    $(MOD_DLKM)/phy-mtk-tphy.ko \
    $(MOD_DLKM)/mtk-eint.ko \
    $(MOD_DLKM)/pinctrl-mtk-common.ko \
    $(MOD_DLKM)/pinctrl-mt8365.ko \
    $(MOD_DLKM)/mtk-pm-domains.ko \
    $(MOD_DLKM)/bq24160-a05.ko \
    $(MOD_DLKM)/lc709203f.ko \
    $(MOD_DLKM)/pwm-mtk-disp.ko \
    $(MOD_DLKM)/mt6357-regulator.ko \
    $(MOD_DLKM)/mtk-pmic-wrap.ko \
    $(MOD_DLKM)/8250_mtk.ko \
    $(MOD_DLKM)/usb-conn-gpio.ko \
    $(MOD_DLKM)/xhci-mtk-hcd.ko \
    $(MOD_DLKM)/mtu3.ko \
    $(MOD_DLKM)/pwm_bl.ko \
    $(MOD_DLKM)/mtk_wdt.ko \
    $(MOD_DLKM)/zsmalloc.ko \
    $(MOD_DLKM)/zram.ko \
    $(MOD_DLKM)/clk-mt8365-mm.ko \
    $(MOD_DLKM)/rtc-mt6397.ko \
    $(MOD_DLKM)/nvmem_mtk-efuse.ko \
    $(MOD_DLKM)/kfifo_buf.ko \
    $(MOD_DLKM)/industrialio-triggered-buffer.ko \
    $(MOD_DLKM)/st_sensors.ko \
    $(MOD_DLKM)/st_sensors_i2c.ko \
    $(MOD_DLKM)/st_accel.ko \
    $(MOD_DLKM)/st_accel_i2c.ko \
    $(MOD_DLKM)/mt6577_auxadc.ko \
    $(MOD_DLKM)/mtk-socinfo.ko \
    $(MOD_DLKM)/mtk-infracfg.ko \
    $(MOD_DLKM)/auxadc_thermal.ko \
    $(MOD_DLKM)/system_heap.ko \
    $(MOD_DLKM)/rfkill.ko \
    $(MOD_DLKM)/cfg80211.ko \
    $(MOD_DLKM)/btif.ko \
    $(MOD_DLKM)/wmt_drv.ko \
    $(MOD_DLKM)/wmt_chrdev_wifi.ko \
    $(MOD_DLKM)/wlan_drv_gen4m.ko \
    $(MOD_DLKM)/bt_drv.ko \
    $(MOD_DLKM)/gps_drv.ko \
    $(MOD_DLKM)/matrix-keymap.ko \
    $(MOD_DLKM)/mt6779-keypad.ko \
    $(MOD_DLKM)/snd-soc-mtk-common.ko \
    $(MOD_DLKM)/snd-soc-mt8365-pcm.ko \
    $(MOD_DLKM)/snd-soc-mt6357.ko \
    $(MOD_DLKM)/extcon-mt6357-accdet.ko \
    $(MOD_DLKM)/mt8365-evk.ko \
    $(MOD_DLKM)/mtk-vpu.ko \
    $(MOD_DLKM)/mtk-vcu.ko \
    $(MOD_DLKM)/mtk_vcodec_common.ko \
    $(MOD_DLKM)/mtk_vdec.ko \
    $(MOD_DLKM)/mtk_venc.ko \
    $(MOD_DLKM)/mtk_mdp_mt8365.ko \
    $(MOD_DLKM)/mt6359-auxadc.ko \
    $(MOD_DLKM)/mtk_imgsensor.ko \
    $(MOD_DLKM)/ion_compat.ko \
    $(MOD_DLKM)/mtk_mdp_cmdq.ko \
    $(MOD_DLKM)/mdp_sync.ko \
    $(MOD_DLKM)/mtk_cam_isp.ko \
    $(MOD_DLKM)/mtk_cam_cal.ko

# Load list: same as above MINUS mt6359-auxadc.ko (keeps iio:device0 for accelerometer)
BOARD_VENDOR_KERNEL_MODULES_LOAD := \
    $(MOD_DLKM)/mtk-rng.ko \
    $(MOD_DLKM)/reset.ko \
    $(MOD_DLKM)/clk-gate.ko \
    $(MOD_DLKM)/clk-mux.ko \
    $(MOD_DLKM)/clk-mtk.ko \
    $(MOD_DLKM)/clk-pll.ko \
    $(MOD_DLKM)/clk-mt8365-apmixedsys.ko \
    $(MOD_DLKM)/clk-mt8365-apu.ko \
    $(MOD_DLKM)/clk-mt8365-cam.ko \
    $(MOD_DLKM)/clk-mt8365-mfg.ko \
    $(MOD_DLKM)/clk-mt8365-vdec.ko \
    $(MOD_DLKM)/clk-mt8365-venc.ko \
    $(MOD_DLKM)/clk-mt8365.ko \
    $(MOD_DLKM)/mediatek-cpufreq.ko \
    $(MOD_DLKM)/mali_kbase.ko \
    $(MOD_DLKM)/mali_mt8183_corex.ko \
    $(MOD_DLKM)/drm_display_helper.ko \
    $(MOD_DLKM)/mtk-cmdq-mailbox.ko \
    $(MOD_DLKM)/mtk-cmdq-helper.ko \
    $(MOD_DLKM)/mtk-mmsys.ko \
    $(MOD_DLKM)/mtk-mutex.ko \
    $(MOD_DLKM)/mediatek-drm.ko \
    $(MOD_DLKM)/panel-a05ba-wuxga.ko \
    $(MOD_DLKM)/i2c-algo-bit.ko \
    $(MOD_DLKM)/i2c-gpio.ko \
    $(MOD_DLKM)/i2c-mt65xx.ko \
    $(MOD_DLKM)/mtk-pmic-keys.ko \
    $(MOD_DLKM)/focaltech-ft8205.ko \
    $(MOD_DLKM)/novatek-nt36xxx.ko \
    $(MOD_DLKM)/mtk_iommu.ko \
    $(MOD_DLKM)/irq-mtk-sysirq.ko \
    $(MOD_DLKM)/mtk-smi.ko \
    $(MOD_DLKM)/mt6397.ko \
    $(MOD_DLKM)/cqhci.ko \
    $(MOD_DLKM)/mtk-sd.ko \
    $(MOD_DLKM)/phy-mtk-mipi-dsi-drv.ko \
    $(MOD_DLKM)/phy-mtk-tphy.ko \
    $(MOD_DLKM)/mtk-eint.ko \
    $(MOD_DLKM)/pinctrl-mtk-common.ko \
    $(MOD_DLKM)/pinctrl-mt8365.ko \
    $(MOD_DLKM)/mtk-pm-domains.ko \
    $(MOD_DLKM)/bq24160-a05.ko \
    $(MOD_DLKM)/lc709203f.ko \
    $(MOD_DLKM)/pwm-mtk-disp.ko \
    $(MOD_DLKM)/mt6357-regulator.ko \
    $(MOD_DLKM)/mtk-pmic-wrap.ko \
    $(MOD_DLKM)/8250_mtk.ko \
    $(MOD_DLKM)/usb-conn-gpio.ko \
    $(MOD_DLKM)/xhci-mtk-hcd.ko \
    $(MOD_DLKM)/mtu3.ko \
    $(MOD_DLKM)/pwm_bl.ko \
    $(MOD_DLKM)/mtk_wdt.ko \
    $(MOD_DLKM)/zsmalloc.ko \
    $(MOD_DLKM)/zram.ko \
    $(MOD_DLKM)/clk-mt8365-mm.ko \
    $(MOD_DLKM)/rtc-mt6397.ko \
    $(MOD_DLKM)/nvmem_mtk-efuse.ko \
    $(MOD_DLKM)/kfifo_buf.ko \
    $(MOD_DLKM)/industrialio-triggered-buffer.ko \
    $(MOD_DLKM)/st_sensors.ko \
    $(MOD_DLKM)/st_sensors_i2c.ko \
    $(MOD_DLKM)/st_accel.ko \
    $(MOD_DLKM)/st_accel_i2c.ko \
    $(MOD_DLKM)/mt6577_auxadc.ko \
    $(MOD_DLKM)/mtk-socinfo.ko \
    $(MOD_DLKM)/mtk-infracfg.ko \
    $(MOD_DLKM)/auxadc_thermal.ko \
    $(MOD_DLKM)/system_heap.ko \
    $(MOD_DLKM)/rfkill.ko \
    $(MOD_DLKM)/cfg80211.ko \
    $(MOD_DLKM)/btif.ko \
    $(MOD_DLKM)/wmt_drv.ko \
    $(MOD_DLKM)/wmt_chrdev_wifi.ko \
    $(MOD_DLKM)/wlan_drv_gen4m.ko \
    $(MOD_DLKM)/bt_drv.ko \
    $(MOD_DLKM)/gps_drv.ko \
    $(MOD_DLKM)/matrix-keymap.ko \
    $(MOD_DLKM)/mt6779-keypad.ko \
    $(MOD_DLKM)/snd-soc-mtk-common.ko \
    $(MOD_DLKM)/snd-soc-mt8365-pcm.ko \
    $(MOD_DLKM)/snd-soc-mt6357.ko \
    $(MOD_DLKM)/extcon-mt6357-accdet.ko \
    $(MOD_DLKM)/mt8365-evk.ko \
    $(MOD_DLKM)/mtk-vpu.ko \
    $(MOD_DLKM)/mtk-vcu.ko \
    $(MOD_DLKM)/mtk_vcodec_common.ko \
    $(MOD_DLKM)/mtk_vdec.ko \
    $(MOD_DLKM)/mtk_venc.ko \
    $(MOD_DLKM)/mtk_mdp_mt8365.ko \
    $(MOD_DLKM)/ion_compat.ko \
    $(MOD_DLKM)/mtk_mdp_cmdq.ko \
    $(MOD_DLKM)/mdp_sync.ko \
    $(MOD_DLKM)/mtk_cam_isp.ko \
    $(MOD_DLKM)/mtk_imgsensor.ko \
    $(MOD_DLKM)/mtk_cam_cal.ko
