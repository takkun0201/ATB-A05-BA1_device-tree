# Stock Android 9 MediaTek camera HAL (camerahalserver, HIDL camera.provider@2.4)
# Files: prebuilt/camera (from ~/stockvendor/out), shims: camshim/

CAM_PATH := device/lenovo/a05ba1/prebuilt/camera

# Compat shims for VNDK 28 -> Android 16 ABI gaps (PropertyMap, gBnConstructorMap)
PRODUCT_PACKAGES += \
    libcamshim_propertymap \
    libcamshim_hidl_map \
    libcamshim_hidl_reg \
    libcamshim_base \
    android.hardware.graphics.mapper@2.1-impl-camshim \
    android.hardware.graphics.mapper@2.0-impl-camshim \
    android.hardware.graphics.allocator@2.0-impl-camshim

# camerahalserver uses /dev/vndbinder (AOSP module + vndservicemanager.rc + sepolicy labels)
PRODUCT_PACKAGES += \
    vndservicemanager

# AOSP libraries the stock HAL needs (vendor variants come from camerahalserver's shared_libs)
PRODUCT_PACKAGES += \
    android.hardware.camera.provider@2.4 \
    android.hardware.camera.device@1.0 \
    android.hardware.camera.device@3.2 \
    android.hardware.camera.device@3.3 \
    android.hardware.camera.device@3.4 \
    android.hardware.camera.common@1.0 \
    android.hardware.power@1.0 \
    android.hardware.power@1.1 \
    android.hardware.power@1.2 \
    android.hidl.allocator@1.0 \
    android.frameworks.sensorservice@1.0 \
    libcamera_metadata \
    libhidltransport.vendor \
    libhwbinder.vendor \
    libexif \
    libjpeg \
    libyuv

# Stock vendor binaries and libraries (prebuilt/camera/Android.bp);
# libladder is the camshim stand-in (ladder_stub.S), not the stock file
PRODUCT_PACKAGES += \
    camerahalserver \
    nvram_daemon \
    camera.device@1.0-impl \
    camera.device@3.2-impl \
    camera.device@3.3-impl \
    camera.device@3.4-external-impl \
    camera.device@3.4-impl \
    gc5035_mipi_front_raw_IdxMgr \
    gc5035_mipi_front_raw_tuning \
    gc5035_mipi_raw_IdxMgr \
    gc5035_mipi_raw_tuning \
    hi556_mipi_raw_front_IdxMgr \
    hi556_mipi_raw_front_tuning \
    hi556_mipi_raw_rear_IdxMgr \
    hi556_mipi_raw_rear_tuning \
    android.hardware.camera.provider@2.4-impl-mediatek \
    android.hardware.camera.provider@2.4-impl \
    vendor.mediatek.hardware.camera.ccap@1.0-impl \
    vendor.mediatek.hardware.camera.security@1.0-impl \
    lib3a.ae.core \
    lib3a.ae \
    lib3a.af.core \
    lib3a.af \
    lib3a.awb.core \
    lib3a.awb \
    lib3a.flash \
    lib3a.log \
    libJpgEncPipe \
    libSonyIMX230PdafLibrary \
    libSonyIMX230PdafLibraryWrapper \
    libSonyIMX338PdafLibrary \
    libSonyIMX338PdafLibraryWrapper \
    libSonyIMX386PdafLibrary \
    libSonyIMX386PdafLibraryWrapper \
    libSonyIMX519PdafLibrary \
    libSonyIMX519PdafLibraryWrapper \
    libaedv \
    libbwc \
    libcam.feature_utils \
    libcam.hal3a.cctsvr \
    libcam.hal3a.log \
    libcam.hal3a.v3.dng \
    libcam.hal3a.v3.lsctbl \
    libcam.hal3a.v3.nvram \
    libcam.hal3a.v3 \
    libcam.halisp \
    libcam.halsensor \
    libcam.iopipe \
    libcam.pdtblgen \
    libcam.utils.sensorprovider \
    libcam.vhdr \
    libcam3a_imem \
    libcamalgo.asd \
    libcamalgo.dngop \
    libcamalgo.eis \
    libcamalgo.fdft \
    libcamalgo.fsc \
    libcamalgo.hdr \
    libcamalgo.ispfeature \
    libcamalgo.lsc \
    libcamalgo.nr \
    libcamalgo \
    libcamalgo.utility \
    libcamalgo.warp \
    libcamdrv \
    libcamdrv_tuning_mgr \
    libcameracustom.eis \
    libcameracustom \
    libcustom_nvram \
    libdpframework \
    libeffecthal.base \
    libfeature.face \
    libfeature.stereo.provider \
    libfeature_3dnr \
    libfeature_eis \
    libfeature_fsc \
    libfeature_lmv \
    libfeature_rss \
    libfile_op \
    libgralloc_extra \
    libhdrproc \
    libhwm \
    libimageio \
    libimageio_plat_drv \
    libimageio_plat_pipe \
    libion_mtk \
    libion_ulit \
    libjpeg-alpha_vendor \
    libladder \
    libm4u \
    libmtk_drvb \
    libmtkcam.eventcallback \
    libmtkcam.featurepipe.capture \
    libmtkcam.featurepipe.streaming \
    libmtkcam.featurepipe.vsdof_util \
    libmtkcam.logicalmodule \
    libmtkcam_3rdparty.core \
    libmtkcam_3rdparty.customer \
    libmtkcam_3rdparty.mtk \
    libmtkcam_3rdparty \
    libmtkcam_debugutils \
    libmtkcam_device3 \
    libmtkcam_device3_app \
    libmtkcam_exif \
    libmtkcam_fdvt \
    libmtkcam_featurepolicy \
    libmtkcam_fwkutils \
    libmtkcam_grallocutils \
    libmtkcam_hwnode \
    libmtkcam_hwutils \
    libmtkcam_imem \
    libmtkcam_imgbuf \
    libmtkcam_metadata \
    libmtkcam_metastore \
    libmtkcam_modulefactory_aaa \
    libmtkcam_modulefactory_custom \
    libmtkcam_modulefactory_drv \
    libmtkcam_modulefactory_feature \
    libmtkcam_modulefactory_utils \
    libmtkcam_modulehelper \
    libmtkcam_pipeline \
    libmtkcam_pipelinemodel \
    libmtkcam_pipelinemodel_adapter \
    libmtkcam_pipelinemodel_capture \
    libmtkcam_pipelinemodel_hbc \
    libmtkcam_pipelinemodel_session \
    libmtkcam_pipelinemodel_utils \
    libmtkcam_pipelinemodel_zsl \
    libmtkcam_pipelinepolicy \
    libmtkcam_rsc \
    libmtkcam_security \
    libmtkcam_stdutils \
    libmtkcam_streamutils \
    libmtkcam_sysutils \
    libmtkcam_tsf \
    libmtkcam_tuning_utils \
    libmtkcam_ulog \
    libnvram \
    libnvram_daemon_callback \
    libnvram_platform \
    libnvram_sec \
    libnvramagentclient \
    libpq_prot \
    libsensorndkbridge \
    libstereoinfoaccessor_vsdof \
    ov5675_mipi_front_raw_IdxMgr \
    ov5675_mipi_front_raw_tuning \
    ov5675_mipi_raw_IdxMgr \
    ov5675_mipi_raw_tuning \
    vendor.mediatek.hardware.camera.ccap@1.0 \
    vendor.mediatek.hardware.camera.frhandler@1.0 \
    vendor.mediatek.hardware.camera.lomoeffect@1.0 \
    vendor.mediatek.hardware.camera.security@1.0 \
    vendor.mediatek.hardware.power@1.1 \
    vendor.mediatek.hardware.power@2.0 \
    vendor.mediatek.hardware.pq@2.0

PRODUCT_COPY_FILES += \
    $(CAM_PATH)/etc/init/camerahalserver.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/camerahalserver.rc \
    $(CAM_PATH)/etc/init/nvram_daemon.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/nvram_daemon.rc \
    $(CAM_PATH)/etc/external_camera_config.xml:$(TARGET_COPY_OUT_VENDOR)/etc/external_camera_config.xml

# Camera properties from the stock vendor build.prop / default.prop
PRODUCT_VENDOR_PROPERTIES += \
    vendor.camera.mdp.dre.enable=0 \
    vendor.camera.mdp.cz.enable=0 \
    ro.vendor.mtk_camera_app_version=3 \
    camera.disable_zsl_mode=1
