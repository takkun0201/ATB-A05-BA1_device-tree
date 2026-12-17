# 純正カメラ HAL（Android 9 / VNDK 28）を Android 16 に組み込む手順

対象: device/lenovo/a05ba1（TAB-A05-BA1, MT8365/MT8168）
カーネル側の互換ドライバはクラウド側で作成済み（a05ba-6.12-camera ブランチ）。
この文書は WSL 側（~/a16）で行う組み込み作業の手順。

## 0. 前提

- target-level 7（FCM 7）でビルドが通っていること（確認済み）。
- 純正 vendor は ~/stockvendor/out に展開済み。
- SELinux は今は permissive のまま（enforcing 用の sepolicy は最後にまとめて作る）。

## 1. カーネルモジュールと vendor_boot

クラウドから届く次のファイルを使う。

| ファイル | 作るデバイス |
|---|---|
| ion_compat.ko | /dev/mtk_ion（MTK 拡張つきの古い ION ABI） |
| mdp_sync.ko | /dev/mdp_sync |
| mtk_mdp_cmdq.ko | /dev/mtk_cmdq（mtk-cmdq-helper に依存） |
| mtk_imgsensor.ko | /dev/kd_camera_hw |
| mtk_cam_sysram.ko | /dev/camera-sysram |
| mtk_cam_isp.ko | /dev/camera-isp |
| mtk_cam_cal.ko | /dev/CAM_CAL_DRV |
| vendor_boot_cam5.img | 上のドライバ用の DT（ispsys / kd_camera_hw / mdp-legacy ノード） |

- 7 つの .ko を device/lenovo/a05ba1 の他の .ko と同じ場所に置き、
  BOARD_VENDOR_KERNEL_MODULES（vendor_dlkm）に追加する。
- modules.load の順番は、mtk-cmdq-helper / mtk-cmdq-mailbox より後に
  mtk_mdp_cmdq.ko を置く。他の 6 つは順不同でよい。
- vendor_boot は vendor_boot_cam5.img を焼く（前の vendor_boot_chip.img の DT に
  カメラ用ノードを足したもの。ramdisk とコマンドラインは同じ）。

## 2. ueventd（デバイスノードの権限）

vendor の ueventd.rc に追加（純正 init.mt8168.rc / ueventd.rc と同じ権限）。

```
/dev/mtk_ion              0660   root       camera
/dev/mtk_cmdq             0664   system     camera
/dev/mdp_sync             0660   system     camera
/dev/camera-isp           0660   system     camera
/dev/camera-sysram        0660   system     camera
/dev/kd_camera_hw         0660   system     camera
/dev/CAM_CAL_DRV          0660   system     camera
```

/dev/ion を camera グループに限るのは、Android 16 の libdmabufheap（Codec2 などが使う
BufferAllocator）が /dev/ion を開けると「古い ION がある」と判断し、CPU キャッシュの同期を
ION の ioctl で行うようになるため。動画再生などに影響しないよう、camerahalserver
（group camera）だけが開けるようにする。所有者を system にすると uid system の
surfaceflinger などが開けてしまうので root にする。

## 3. 純正 vendor から入れるもの

`~/cam_needed.txt` の依存関係のうち「純正 vendor にある」ものを全部、
`lib64` と `lib` の両方とも、PRODUCT_COPY_FILES か cc_prebuilt_library_shared で
/vendor にそのまま入れる。最低限、次を含むこと。

- bin/hw/camerahalserver
- lib64/hw/android.hardware.camera.provider@2.4-impl-mediatek.so ほか lib64/hw の camera 関係
- lib64 の libcam* / libmtkcam* / libimageio* / lib3a* / libcamalgo* / libcameracustom* /
  *_tuning.so / camera.device@*-impl.so / vendor.mediatek.hardware.camera.*@1.0.so
- それらの依存: libdpframework.so, libion_mtk.so, libion_ulit.so, libnvram.so,
  libcustom_nvram.so, libnvram_sec.so など cam_needed.txt で「純正 vendor」と出たもの全部
- etc/init/camerahalserver.rc
- etc/camera 関係の設定ファイル（etc/ 以下で camera / cam / mtkcam / isp を含むもの）
- 純正 vendor の nvram 関係: bin/nvram_daemon, etc/init の nvram_daemon の定義
  （nvdata は既に /mnt/vendor/nvdata にマウントされている）

vendor の build.prop にあったカメラ関係のプロパティ（`grep -i cam ~/stockvendor/out/build.prop`）
も PRODUCT_VENDOR_PROPERTIES に移す。

## 4. Android 16 のソースから vendor 用にビルドするもの

cam_missing.txt の「どこにもない」15 個を PRODUCT_PACKAGES に入れて vendor 版を作る。

```
android.hardware.camera.provider@2.4
android.hardware.camera.device@1.0
android.hardware.camera.device@3.2
android.hardware.camera.device@3.3
android.hardware.camera.device@3.4
android.hardware.camera.common@1.0
android.hardware.power@1.0
android.hidl.allocator@1.0
android.frameworks.sensorservice@1.0
libcamera_metadata
libhidltransport
libhwbinder
libexif
libjpeg
libyuv
```

vendor 版が作れないモジュール（vendor_available でないもの）があれば、
その名前とエラーを報告すること。

## 5. 互換ライブラリ（シム）

`camshim/` を device/lenovo/a05ba1/camshim/ に置き、PRODUCT_PACKAGES に

```
libcamshim_propertymap
libcamshim_hidl_map
libcamshim_hidl_reg
```

を追加する。そのうえで、純正のバイナリに NEEDED を足す（コピーする前の一時ファイルに対して行う）。

```bash
patchelf --add-needed libcamshim_propertymap.so lib64/libmtkcam_stdutils.so
for f in ccap frhandler lomoeffect security; do
  patchelf --add-needed libcamshim_hidl_map.so lib64/vendor.mediatek.hardware.camera.$f@1.0.so
done
patchelf --add-needed libcamshim_hidl_reg.so bin/hw/camerahalserver
```

- libcamshim_propertymap: Android 9 の libutils にあった android::PropertyMap。
- libcamshim_hidl_map: VNDK 28 の libhidlbase のグローバル変数
  `android::hardware::details::gBnConstructorMap` を同じメモリ配置で提供する。
- libcamshim_hidl_reg: 起動時に上の 4 つの HIDL ライブラリを読み込み、
  登録された Bn コンストラクタを Android 16 の getBnConstructorMap() に移す。

32bit 側（lib/）は camerahalserver が 64bit なので不要。

## 6. VINTF manifest

device の manifest（target-level 7）に追加。

```xml
<hal format="hidl">
    <name>android.hardware.camera.provider</name>
    <transport>hwbinder</transport>
    <fqname>@2.4::ICameraProvider/internal/0</fqname>
</hal>
<hal format="hidl">
    <name>vendor.mediatek.hardware.camera.ccap</name>
    <transport>hwbinder</transport>
    <version>1.0</version>
    <interface>
        <name>ICCAPControl</name>
        <instance>default</instance>
    </interface>
</hal>
```

- vendor.mediatek.* のインターフェース名とインスタンス名は、純正の
  etc/vintf/manifest.xml の該当部分をそのまま写すこと（上の ccap は例）。
- vendor.mediatek.* が device manifest に入ると、framework 側の
  compatibility matrix に無いので VINTF チェックで引っかかる可能性がある。
  その場合は vendor.mediatek.* は manifest に書かず（camerahalserver 内の登録が
  失敗するだけで、カメラ本体には関係しない）、camera.provider だけにする。

## 7. フレームワーク側の設定

- frameworks/native/data/etc の android.hardware.camera*.xml（背面・前面・full など
  純正 system にあったもの）を PRODUCT_COPY_FILES で vendor/etc/permissions へ。
- 純正 vendor/etc/media_profiles_V1_0.xml があれば vendor/etc へ。

## 8. 確認

ビルド後、次を報告すること。

1. `readelf -d` で camerahalserver と libmtkcam_stdutils.so の NEEDED に
   シムが入っていること。
2. VINTF チェックの結果。
3. 未解決シンボルの再チェック（前回 cam_missing.txt を作ったのと同じ方法で）。
   前回の 2 件（gBnConstructorMap / PropertyMap）が消えていること。

## 9. 追加のシム（libnvram / libladder）

### libnvram.so → libcamshim_base

Android 9 の libbase の `android::base::StartsWith(const std::string&, const char*)` と
`Trim(const std::string&)` を、古いシグネチャのまま提供する。

```bash
patchelf --add-needed libcamshim_base.so lib64/libnvram.so
```

PRODUCT_PACKAGES に `libcamshim_base` を追加。

### libladder.so → 置き換え

純正の libladder.so は、Android 9 の libunwindstack を使うデバッグ用のバックトレース
ライブラリで、Android 16 の vendor には libunwindstack が無いので読み込めない。
ほかの純正ライブラリ（libion_ulit.so など）はバックトレースを出すためだけに使っているので、
使われている関数をすべて「何もしないで 0 を返す」関数に置き換えたものを作る。

```bash
cd device/lenovo/a05ba1/camshim
NM=prebuilts/clang/host/linux-x86/llvm-binutils-stable/llvm-nm ./gen_ladder_stub.sh ~/stockvendor/out ladder_stub.S
```

（llvm-nm の場所は環境に合わせる。PATH にあれば NM の指定は不要。）

- 生成された ladder_stub.S の関数一覧を報告すること。
- 純正の libladder.so は vendor に入れず、この `libladder` モジュール（PRODUCT_PACKAGES に追加）を
  /vendor/lib64/libladder.so として入れる。
- 依存チェックで libunwindstack.so が消えていることを確認する。

## 10. 動かす前に確認すること（Android 16 側の部品との相性）

カーネルや純正ライブラリの ABI とは別に、Android 16 側の部品と噛み合わないと
動かない場所がある。次を調べて報告すること。

1. **gralloc / mapper**（最重要）
   - 純正のカメラライブラリ全部（lib64 の libcam* / libmtkcam* / libimageio* /
     libdpframework.so / camera.device@*-impl.so / hw/*camera*）の NEEDED に、
     `android.hardware.graphics.mapper@*`、`android.hardware.graphics.allocator@*`、
     `libgralloc_extra.so`、`libgralloctypes`、`libui` のどれが入っているか。
   - 今の Android 16 のビルドで使っている gralloc の実装の名前（minigbm / mali /
     その他）と、/vendor/lib64/hw に HIDL の mapper の実装
     （android.hardware.graphics.mapper@2.0-impl*.so、@3.0、@4.0）があるか。
   - 純正の libgralloc_extra.so は MTK の gralloc の handle の中身を直接読む。
     今の gralloc が MTK のものでなければ、gralloc_extra_query は失敗するか
     おかしな値を返す。libgralloc_extra.so の NEEDED と、どの gralloc の
     ヘッダーに依存しているか（strings で "gralloc" "private_handle" などを含む行）も報告。
2. **vndservicemanager**: camerahalserver は /dev/vndbinder を使う。
   /vendor/bin/vndservicemanager が入っていて、起動しているか。
3. **hwservicemanager**: HIDL の audio が動いているので起動しているはずだが、念のため確認。
4. **mtk_sched / fdvt / MTK_SMI**: /dev/mtk_sched、/dev/camera-fdvt、/dev/MTK_SMI、
   /dev/mtk_mmdvfs は今回は用意していない。libcamalgo.so、libmtkcam_fdvt.so、
   libbwc.so がこれらを開けないときにエラーで止まるか、続行するかは実機で確認する。
5. **ladder_stub.S**: 生成された関数一覧を報告（使う前にクラウド側で中身を確認する）。

## 11. gralloc の互換層（mapper 2.1 と libgralloc_extra）

今の Android 16 の gralloc は Arm Mali（AIDL allocator + native mapper @5.0）で、
純正 HAL が使う HIDL mapper@2.0 と MTK の libgralloc_extra（MTK の handle と GED が前提）は
どちらも動かない。次の 2 つで置き換える。

### mapper 2.1（camshim/mapper）

- モジュール `android.hardware.graphics.mapper@2.1-impl-camshim` を PRODUCT_PACKAGES に追加する。
  /vendor/lib64/hw/android.hardware.graphics.mapper@2.1-impl.so として入る。
- FCM 7 は mapper の HIDL 2.0 を許していないので、2.1 として宣言する（2.1 は 2.0 を継承している
  ので、HAL の IMapper@2.0::getService() もこれを見つける）。device の manifest に追加：

```xml
<hal format="hidl">
    <name>android.hardware.graphics.mapper</name>
    <transport arch="32+64">passthrough</transport>
    <version>2.1</version>
    <interface>
        <name>IMapper</name>
        <instance>default</instance>
    </interface>
</hal>
```

- libui の GraphicBufferMapper は Gralloc5（今の native mapper）を最優先で使うので、この宣言で
  framework や surfaceflinger が HIDL の mapper に切り替わることはない。
- ビルドで GraphicBufferMapper の関数の形が合わないエラーが出たら、内容を報告すること。

### libgralloc_extra（camshim/gralloc_extra）

- 純正の libgralloc_extra.so を prebuilt から外し、このモジュール `libgralloc_extra` を
  PRODUCT_PACKAGES に追加する（同じ名前で /vendor/lib64/libgralloc_extra.so に入る）。
- 純正の libged.so は、純正 libgralloc_extra.so 以外に NEEDED しているものが無ければ外す
  （ほかにあれば、どのファイルかを報告）。
- 問い合わせへの答え方は gralloc_extra.cpp の先頭のコメントのとおり。ION の fd は
  Mali の handle の data[0]（dma-buf）を返す。

### 確認

- 未解決シンボルの再チェック（libgralloc_extra の差し替え後に 0 件のまま）。
- VINTF が COMPATIBLE のまま。

## 12. /dev/ion ではなく /dev/mtk_ion

/dev/ion が存在するだけで、AOSP の Codec2（libcodec2_vndk の C2AllocatorIon）は古い ION を使おうとし、
開けずに abort する（実機で確認）。そのため ion_compat のノード名は mtk_ion にし、vendor 版の libion
（system/memory/libion/ion.c の ion_open）だけが /dev/mtk_ion を開くようにパッチする。
system 側の libion と libdmabufheap は /dev/ion を見ないので、従来どおり dma-buf heap を使う。

## 13. allocator@2.0（passthrough）

libmtkcam_grallocutils は IAllocator@2.0::getService("default") が取れないと
"gralloc-alloc is missing" で abort する（実機で確認）。camshim/allocator が
GraphicBufferAllocator（AIDL allocator）に中継する passthrough 実装。
/vendor/lib64/hw/android.hardware.graphics.allocator@2.0-impl-camshim.so に入れ、vendor manifest に
次を追加する。

```xml
<hal format="hidl">
    <name>android.hardware.graphics.allocator</name>
    <transport arch="32+64">passthrough</transport>
    <version>2.0</version>
    <interface>
        <name>IAllocator</name>
        <instance>default</instance>
    </interface>
</hal>
```

passthrough なのでハンドルは callback の間だけ有効。純正ライブラリは callback の中で
importBuffer（clone）するのを逆アセンブルで確認済みなので、callback の後に解放する。

## 14. mapper 2.0 の名前でも入れる

HIDL の passthrough の読み込み処理は「要求された版」の名前（<package>@2.0-impl*.so）で .so を探す。
libmtkcam_grallocutils は IMapper@2.0::getService を呼ぶので、mapper@2.1-impl.so だけでは
null が返り、createDescriptor でヌル参照して落ちた（実機で確認）。同じ実装を
hw/android.hardware.graphics.mapper@2.0-impl-camshim.so としても入れる。manifest の宣言は 2.1 のままでよい
（2.0 の検索は 2.1 の宣言で通る）。

## 15. NV12 は NV21 として報告する

libmtkcam_grallocutils の queryStaticInfo が受け付ける形式（逆アセンブルで確認）：
RGBA_8888(1)、RGB_888(3)、BGRA_8888(5)、NV21(0x11)、YUY2(0x14)、RAW16(0x20)、BLOB(0x21)、
RAW_OPAQUE(0x24)、0x111、YV12、Y8。NV12（0x3231564E）、IMPLEMENTATION_DEFINED、YCbCr_420_888 は
"Not support format" で失敗する（実機で確認）。Mali は柔軟な形式を NV12 で確保するので、
gralloc_extra は NV12 を NV21 として返す（配置は同じで U/V が逆）。色の入れ替わりは別途直す。

## 16. lockYCbCr も NV21 として返す（camerahalserver だけ）

純正 HAL は NV21 の色差プレーンの先頭を cr のポインタから求める（plane0 = cr - y、
plane1 = 全体 - (cr - y)）。NV12 のまま cb を先頭として返すと 1 バイトずれて
"Bad image buffer at 1-th plane: ... > heap bufSize" になった（実機で確認）。
mapper の lockYCbCr は、NV12（chroma_step 2、cr == cb + 1）のとき cr と cb を入れ替えて返す。
HIDL の mapper は zygote などにも読み込まれるので、入れ替えは camerahalserver の中だけにする。
