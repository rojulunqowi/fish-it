# AZVA Fish It 1.1.0

## GitHub

File `AZVAMain.lua` di root adalah distribusi standalone yang siap diunggah. Unggah isi folder proyek ini ke branch `main`, lalu ganti `USERNAME` dan `REPOSITORY` pada loader berikut.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/USERNAME/REPOSITORY/refs/heads/main/AZVAMain.lua"))()
```

Loader memerlukan runtime client yang mendukung `game:HttpGet` dan `loadstring`. Untuk Roblox Studio gunakan place di folder dist. Repository harus dapat diakses oleh runtime yang mengambil URL raw.

Edit modul di `src/`, jalankan `npm run build`, lalu commit hasil `AZVAMain.lua` dan `dist/` bersama sumber. GitHub Actions menjalankan build dan tes serta memeriksa hasil generated.

Pembaruan utility hub Luau modular untuk pemantauan dan tindakan lokal yang diizinkan game. Versi ini mempertahankan sumber modular dan menyediakan distribusi satu file serta place Studio.

## Menjalankan

Buka `dist/AZVA-Fish-It.rbxlx` di Roblox Studio lalu tekan Play. Untuk game milik Anda, pindahkan LocalScript AZVA dan folder src dari StarterPlayerScripts. RightShift menampilkan UI, End menutup hub, F4 membuka Dashboard, dan F8 menghentikan modul.

`dist/AZVA-Fish-It.lua` adalah chunk standalone untuk runtime client Luau yang mendukung Roblox API. Chunk mengembalikan objek aplikasi. Jangan menjalankan dua salinan pada client yang sama.

## Fitur tambahan

- Kontrol fishing melalui provider game yang menyediakan start dan stop, statistik sesi dan pemantauan stuck.
- Pelacak koleksi, ukuran per jenis ikan, filter kelangkaan dari urutan resmi, serta favorit.
- Pengingat acara menjelang akhir jika waktu tersedia, pengaturan jenis acara, dan otomasi totem, chest, serta Loch Ness melalui provider resmi.
- Browser lokasi, waypoint dan teleport yang memerlukan provider game.
- Riwayat harga dan ketersediaan, pembelian terkonfirmasi, auto buy weather/charm dengan anggaran, serta auto sell dengan perlindungan favorit dan kelangkaan.
- Konsol log dengan filter, tooltip sidebar dan kontrol kamera lokal.
- Konfigurasi 1.0.0 dapat dimigrasikan ke 1.1.0. Pengaturan otomasi tersimpan, tetapi tindakan otomatis selalu memerlukan konfirmasi baru setiap sesi.

## Batas integrasi

Tidak ada API Fish It yang diasumsikan tersedia. Tanpa provider milik game, tindakan ditampilkan sebagai Unsupported. Tidak ada pencarian remote, perubahan posisi karakter, bypass, atau pemalsuan hasil. Integrasi hanya untuk game yang Anda kelola atau yang secara eksplisit mengizinkan tindakan tersebut.

LocalScript milik game dapat mengirim observasi melalui bridge di PlayerGui. Contoh berikut mengasumsikan GameActions berisi BindableFunction yang sudah diimplementasikan oleh pemilik game.

```lua
local player = game:GetService("Players").LocalPlayer
local bridge = player:WaitForChild("PlayerGui"):WaitForChild("AZVA_Fish_It_Bridge")
local actions = player:WaitForChild("PlayerScripts"):WaitForChild("GameActions")
bridge:Invoke("registerActions", {
    startFishing = actions:WaitForChild("StartFishing"),
    stopFishing = actions:WaitForChild("StopFishing"),
    purchase = actions:WaitForChild("Purchase"),
})
-- Kirim hanya hasil yang benar-benar dilaporkan game.
-- bridge:Invoke("catch", {name = fishName, rarity = rarity, size = size})
```

Bridge menerima jenis observasi berikut.

| Jenis | Payload |
| --- | --- |
| catch | {name, rarity?, mutation?, size?, collection?} |
| activity | {name} |
| event | {name, active, category?, endsAt?} |
| inventory, catalog, fishCatalog | Array {name, rarity?, category?, quantity?, price?, currency?, description?, available?, collection?} |
| merchant | {name, active} |
| purchase | {name, price?} |
| locations | Array {name, x, y, z} |
| rarityOrder | Array nama kelangkaan dari terendah ke tertinggi |

Kategori event menggunakan pirateChest, lochNess, totem, weather atau special. endsAt memakai Unix timestamp. Data observasi bersifat sesi dan tidak dibuat secara otomatis.

## Kontrak tindakan

Provider berupa BindableFunction lokal yang menerima satu tabel dan mengembalikan true hanya setelah tindakan benar-benar berhasil. Provider bertanggung jawab memeriksa hak akses dan kondisi aktual melalui mekanisme resmi game. Server tetap harus memvalidasi setiap tindakan.

| Nama | Payload |
| --- | --- |
| startFishing, stopFishing | {} |
| spawnTotem | {} |
| claimPirateChest, lochNess | {name} |
| teleport | {name, x, y, z} |
| purchase | {name, expectedPrice, expectedCurrency = "Game"} |
| sell | {items = {{name, quantity, rarity}, ...}} |

stopFishing harus aman dipanggil berulang kali. Provider purchase harus menolak harga atau mata uang yang berubah dan tidak boleh memicu pembelian uang nyata atau Robux. Provider sell harus memeriksa inventaris, identitas item dan izin terkini sebelum menjual. Nama item yang ambigu atau kelangkaan tidak dikenal dilewati oleh perencana penjualan.

Auto buy hanya membeli item weather/charm bermata uang Game, masing-masing maksimal sekali per sesi aktivasi dan dalam anggaran yang disetujui. Auto sell memerlukan daftar item, urutan kelangkaan resmi, perlindungan favorit dan persetujuan eksplisit untuk sesi. Keduanya memproses pembaruan katalog atau inventaris berikutnya. Perubahan kebijakan menghentikan tindakan berikutnya. Stop All menghentikan penjadwalan baru. Tindakan yang sudah diterima game mungkin tetap selesai dan tidak dapat dibatalkan oleh hub.

## Konfigurasi dan privasi

Save memakai penyimpanan lokal jika API tersedia, atau memori sesi. Export menghapus URL webhook. Save lokal dapat menyimpan URL dalam teks biasa. Webhook memerlukan HTTPS dan opt-in. Pengiriman test menghubungi endpoint nyata.

## Build dan pengujian

```sh
npm run build
npm ci
npm test
```

Build hanya memerlukan Node.js. Tes menggunakan luau-web dan simulasi API Roblox. Buka `dist/AZVA-Fish-It-tests.rbxlx` di Studio dan tekan Play untuk pengujian dengan API Roblox. Lihat TESTING_REPORT.md untuk cakupan yang sudah dijalankan dan batas verifikasi.

Sumber terdapat di src, tes di tests, dan alat build di tools. Lihat ARCHITECTURE.md dan CHANGELOG.md untuk detail.
