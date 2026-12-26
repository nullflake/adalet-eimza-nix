# Adalet E-İmza için Nix flake

Adalet Bakanlığı'nın [Adalet E-İmza](https://eimza.adalet.gov.tr) uygulamasını
NixOS'a kurar. Uygulama UYAP, Adalet Bakanlığı, Yargıtay ve Danıştay sitelerinde
e-imza ile giriş yapmayı ve imza atmayı sağlar. e-Devlet ve KEP gibi diğer
sitelerde çalışmaz.

Resmî bir proje değildir. Bu depo uygulamanın kendisini içermez: uygulama
kurulum sırasında bakanlığın, AKİS kart sürücüsü TÜBİTAK'ın sunucusundan
indirilir. İkisi de özgür yazılım değildir.

NixOS unstable üzerinde AKİS kartla UYAP Avukat Portal'a giriş denendi. Aynı kart
ve sürücüyle UYAP Doküman Editörü'nde UDF imzalama da denendi, ancak editör bu
pakete dahil değildir. Başka marka kartlar kendi sürücülerini gerektirebilir.
Yalnızca `x86_64-linux` desteklenir.

## Kurulum

Flake girdisini ekleyin:

```nix
inputs.adalet-eimza = {
  url = "github:nullflake/adalet-eimza-nix";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

Modülü içe aktarın ve açın. Bunun için `inputs`, `specialArgs` içinde olmalıdır:

```nix
{ inputs, ... }:
{
  imports = [ inputs.adalet-eimza.nixosModules.default ];

  programs.adalet-eimza.enable = true;
}
```

Modül, uygulamayı kurar ve kart okuyucu servisini (`pcscd`) açar. Özgür olmayan
paketlere izin vermeniz gerekir: `nixpkgs.config.allowUnfree = true;` veya
`allowUnfreePredicate` ile `adalet-eimza` ve `libakisp11`.

## Kullanım

1. Kart okuyucuyu veya token'ı takın. Kurulum sırasında takılıysa çıkarıp yeniden
   takın.
2. Menüden **Adalet E-İmza**'yı başlatın. Pencere açılmaz, simgesi tepside
   görünür. Oturum açılışında kendiliğinden başlamaz.
3. Simgeden **Sertifikaları Göster** ile kartın okunduğunu doğrulayın.
4. UYAP portalında e-imza ile girişi seçin. Tarayıcı localhost veya yerel ağ izni
   isterse onaylayın.

Art arda yanlış PIN girişi kartı kilitler.

## Sorun giderme

- **Kart görünüyor, sertifika yok:** Yeni kart henüz etkinleştirilmemiş olabilir.
  Kartı veren kurumun adımlarını izleyin. TÜRKTRUST'ın bunun için kullandığı
  [Palma](https://www.turktrust.com.tr) programı yalnızca Windows'ta çalışır.
- **Okuyucu görünmüyor:** Uygulama yalnızca içinde kart olan okuyucuları listeler.
  Kartın takılı olduğunu kontrol edin, okuyucuyu çıkarıp yeniden takın.
- **Diğer sorunlar:** Tepsi menüsündeki **Hata Kaydı**'na bakın. Oradaki
  `no system roots found` uyarısı zararsızdır: Java kendi sertifika listesini
  kullanır. Kaydı paylaşmadan önce kişisel bilgilerinizi silin.

## Geliştirme

| İş | Komut |
| --- | --- |
| Derle | `nix build` |
| Yeni sürümlere geç | `nix run .#update` |
| Sanal makinede test et | `nix build -L .#checks.x86_64-linux.nixos` |
| Biçimlendir | `nix fmt` |

`nix run .#update`, uygulamanın ve kart sürücüsünün son sürümlerini resmî
kaynaklarından bulup `nix/sources.json` dosyasına yazar. Ardından testi
çalıştırın. Eski sürümler bakanlığın sunucusundan kaldırıldığı için paket düzenli
güncellenmelidir.

## Lisans

Bu depodaki dosyalar [MIT](LICENSE) lisanslıdır. Lisans, indirilen uygulamayı ve
kart sürücüsünü kapsamaz.
