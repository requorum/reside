# ReSIDE kurulumu

[RU](README.RU.MD) · [EN](README.EN.MD) · [TR](README.TR.MD)

[ReSIDE v0.0.3](https://github.com/requorum/reside/releases/tag/v0.0.3)

[![Son sürümün indirmeleri](https://img.shields.io/github/downloads/requorum/reside/latest/total)](https://github.com/requorum/reside/releases/latest)

ReSIDE Server, VPS üzerinde Docker ile çalışır. Yönetim panelini tarayıcıdan açın. Konteynerde tek yürütülebilir dosya bulunur. Web sitesi ayrı çalışır.

## Hazırlık

Discord ile [hesabınıza](https://lk.re-side.dev) giriş yapın. Kahraman yuvalarını ve hesap UUID değerini alın. Sudo erişimli temiz bir Debian 12/13 veya Ubuntu 24.04 AMD64 VPS kullanın. HTTPS için sunucuya doğrudan genel bir IPv4 adresi atayın. TCP 80 ve 443 bağlantılarına izin verin. 8080 portunu dış erişime kapatın.

## Tek komutla kurulum

Yükleyici root olarak çalışır. Önce install.sh ve nginx-ip.sh dosyalarını inceleyin. UUID, IP adresi ve ACME e-posta adresini hazırlayın. HTTPS kurulumuyla Let’s Encrypt koşullarını kabul edersiniz.

```bash
f=$(mktemp) && wget -qO "$f" https://raw.githubusercontent.com/requorum/reside/main/install.sh && sudo bash "$f" --https
```

## Sürüm arşivinden kurulum

Bu yöntem imajı sürüm arşivinden yükler. Önce Docker Engine, Compose v2 ve GitHub CLI araçlarını kurun.

```bash
gh repo clone requorum/reside reside-install && cd reside-install
gh release download v0.0.3 -R requorum/reside -p reside-docker-amd64.tar.gz
sudo bash install.sh --archive reside-docker-amd64.tar.gz
sudo bash nginx-ip.sh
```

## Elle kurulum

Yalnızca .env ve docker-compose.yml oluşturmak için indirdiğiniz install.sh dosyasını --generate-only ile çalıştırın. Mevcut dosyalar korunur. Elle başlatmak için önce Docker Engine, Compose v2 ve imajı hazırlayın.

```bash
sudo bash install.sh --generate-only
sudo sh -c "cd /opt/reside && docker compose config --quiet && docker compose up -d"
```

## Bağlantı

Cihazı hesabınızdan onaylayın. [Web istemcisini](https://do.re-side.dev) açın → Servers → Add. Bir ad, https://IP_ADRESINIZ ve RESIDE_WEB_TOKEN değerini girin. Etkinleştirmeden sonra kurulum ayarlarını ve data klasörünü birlikte saklayın. Anahtarları paylaşmayın.

```bash
sudo less /opt/reside/.env
sudoedit /opt/reside/.env
sudo sh -c "cd /opt/reside && docker compose up -d --force-recreate"
```

## Sertifika yenileme

nginx-ip.sh yalnızca bu hizmete ayrılmış bir IP içindir. HTTP-01, Certbot ve systemd zamanlayıcısını kullanır. IP sertifikası altı gün geçerlidir. Yenileme günde iki kez kontrol edilir. 80 portunu açık tutun. NAT veya IPv6 için ayrı bir proxy yapılandırın.

```bash
sudo systemctl list-timers reside-renew.timer
sudo /opt/reside-acme/venv/bin/certbot renew --cert-name reside-ip --dry-run
sudo nginx -t
```

## Güncelleme ve yedekleme

Sunucuyu durdurun. data ve .env dosyalarını güvenli bir yere birlikte yedekleyin. RESIDE_VERSION için yayımlanmış bir sürüm seçin. Geri dönmek için eski sürümü ve uyumlu yedeği geri yükleyin.

```bash
sudo sh -c 'cd /opt/reside && docker compose stop && umask 077 && tar czf /root/reside-$(date +%Y%m%d-%H%M%S).tgz .env docker-compose.yml data'
sudoedit /opt/reside/.env
sudo sh -c "cd /opt/reside && docker compose pull && docker compose up -d"
```

## Sorun giderme

Kök sayfada 404 normaldir. 401 için anahtarı, 502 için konteyneri ve cihaz onayını kontrol edin. HTTPS hatalarında IP, portlar ve zamanlayıcıyı kontrol edin. MCP varsayılan olarak kapalıdır. RESIDE_MCP_ENABLED=true ile /mcp Bearer erişimi açılır. RESIDE_MCP_ALLOW_CONTROL=true değişikliklere izin verir. Aynı anahtar normal API erişimi de sağlar. Hata bildirimine sürümü, adımları ve gizli bilgilerden arındırılmış günlükleri ekleyin.

```bash
sudo sh -c "cd /opt/reside && docker compose ps && docker compose logs --tail 40"
sudo journalctl -u reside-renew.service -n 20
```

Yeni kurulumda sürümü seçmek için `--version X.Y.Z` kullanın. Mevcut kurulumda `.env` dosyasındaki `RESIDE_VERSION` değerini değiştirin. Arşiv kurulumu yerel imajı kullanır ve etiket Compose yapılandırmasıyla eşleşmezse durur.

## Ortam değişkenleri

Kurucu `/opt/reside/.env` dosyasını oluşturur. Düzenledikten sonra `/opt/reside` dizininde `sudo docker compose up -d` çalıştırın. Mevcut kurulumlarda bu sürümün Compose şablonunu kullanın ve özel portları ve birimleri koruyun. İkili dosyayı doğrudan başlatırken değişkenleri işlem ortamına aktarın.

| Değişken | Varsayılan | Amaç |
|---|---|---|
| `RESIDE_VERSION` | `0.0.3` | İmaj etiketi. Compose okur. |
| `RESIDE_WEB_TOKEN` | — | Sunucu erişim belirteci. MCP için en az 32 görünür ASCII karakteri. |
| `RESIDE_MCP_ENABLED` | `false` | MCP tanılama ve sorgularını açar. |
| `RESIDE_MCP_ALLOW_CONTROL` | `false` | MCP’ye ayarları ve hesapları yönetme izni verir. MCP_ENABLED gerekir. |
| `RESIDE_HEALTH_KEY` | — | Ayrı ve boş olmayan anahtar System Health’i açar. |
| `RESIDE_CORS_ORIGINS` | — | Virgülle ayrılan ek tarayıcı kaynakları. `https://panel.example:8443` gibi şema ve port ile yazın. Yalın IP adresleri HTTPS kullanır. HTTP için `http://` önekini açıkça belirtin. `RESIDE_WEB_TOKEN` gerekir. |
| `RESIDE_LOG_ARCHIVE` | `false` | Döngülü günlük arşivini açar. |
| `RESIDE_SIDE_STORAGE` | `false` | sys.side depolamasını açar. Mevcut veritabanı bu modu gerektirir. |
| `RESIDE_SECRET_KEY` | — | Base64 kodlu 32 bayt harici şifreleme anahtarı. Ayarlanmazsa yerel anahtar kullanılır. Mevcut veriler için değiştirmeyin. |
| `RESIDE_DATA_DIR` | `/data` | Kapsayıcı veri dizini. Özel yol, eşleşen bir birim gerektirir. |
| `RESIDE_DEVICE_FILE` | `/data/reside-device.bin` | Cihaz etkinleştirme dosyası. |
| `RESIDE_TLS_TERMINATED` | `1` | HTTPS ters vekil sunucuda sonlanır. Kurucu bunu ayarlar. |
| `RESIDE_TRUSTED_PROXY_IPS` | — | Virgülle ayrılmış güvenilir ters vekil sunucu IP’leri. |
| `RESIDE_ALLOW_INSECURE_LAN` | `0` | Güvenilir yerel ağda güvensiz HTTP’ye izin vermek için 1 kullanın. |
| `RESIDE_VERBOSE_LOG` | — | Herhangi bir değer ayrıntılı günlüğü açar. Kapatmak için değişkeni kaldırın. |
| `RESIDE_UI_SELECTED_PUBLICATION_INTERVAL_MS` | `50` | Seçili hesap yayın aralığı, ms. |
| `RESIDE_UI_FLEET_PUBLICATION_INTERVAL_MS` | `250` | Filo yayın aralığı, ms. |
| `RESIDE_UI_ACCOUNTS_PUBLICATION_INTERVAL_MS` | `500` | Hesap listesi yayın aralığı, ms. |
| `RESIDE_V2_DETAIL_BATCH_INTERVAL_MS` | `33` | Ayrıntılı harita paket aralığı, ms. |
| `RESIDE_V2_SUMMARY_BATCH_INTERVAL_MS` | `500` | Özet paket aralığı, ms. |
| `RESIDE_V2_FLEET_BATCH_INTERVAL_MS` | `33` | Filo paket aralığı, ms. |
| `RESIDE_V2_BATCH_MAX_OPERATIONS` | `128` | Harita farkı için işlem sınırı. |
| `RESIDE_V2_BATCH_MAX_BYTES` | `524288` | Harita farkı boyut sınırı, bayt. |

## İstemci ve tarayıcı uzantısı

Windows masaüstü istemcisi [`reside-client.exe`](https://github.com/requorum/reside/releases/latest/download/reside-client.exe) için lisans gerekir. Windows için [`reside-remote.exe`](https://github.com/requorum/reside/releases/latest/download/reside-remote.exe) yalnızca CAPTCHA çözmek içindir. Sunucu adresinizi ve erişim belirtecinizi girin.

Tarayıcı uzantısı gerekiyorsa [`browser-extension.zip`](https://github.com/requorum/reside/releases/latest/download/browser-extension.zip) dosyasını indirin, arşivi açın ve uzantılar sayfasında geliştirici moduyla klasörü yükleyin.

## MCP ile yapılandırma

Sunucu ve hesap durumunu denetlemek, tanılama günlüklerini okumak ve modül, koşul ve zamanlama ayarlarında yardım almak için MCP uyumlu bir aracı bağlayın.

1. `.env` dosyasında `RESIDE_MCP_ENABLED=true` ayarlayın. MCP varsayılan olarak kapalıdır.
2. En az 32 görünür ASCII karakteri içeren bir `RESIDE_WEB_TOKEN` kullanın ve `sudo docker compose up -d` ile kapsayıcıyı yeniden oluşturun.
3. Araca `https://SUNUCUNUZ/mcp` HTTP MCP uç noktasını verin. `Authorization: Bearer <belirteç>` başlığını aracın gizli bilgi deposundan yapılandırın.
4. Tanılama için `RESIDE_MCP_ALLOW_CONTROL=false` bırakın. Güvenilir aracın ayarları uygulaması veya hesapları yönetmesi gerekiyorsa `true` kullanın.

Web belirteci normal API’ye de erişim sağlar. Üçüncü taraf araçların erişimini ters vekil sunucuda `POST /mcp` ile sınırlayın ve belirteci vekil sunucuda ekleyin.

## Docker olmadan yerel çalıştırma

Başlatıcıyı ve sürüm ikili dosyasını aynı klasöre koyun. Windows’ta `reside-server.exe` yanındaki `start-server.bat` dosyasını çalıştırın. Linux’ta `start-server.sh` dosyasını `reside-server` yanına koyun, `chmod +x reside-server start-server.sh` komutunu, ardından `./start-server.sh` komutunu çalıştırın.

Sunucu `http://127.0.0.1:8080` adresini dinler. Windows’ta MCP için terminalde `RESIDE_WEB_TOKEN` ayarlayın ve aynı terminalde `start-server-mcp.bat` dosyasını çalıştırın. Linux’ta belirteci ve `RESIDE_MCP_ENABLED=true` değerini ortamda ayarlayın. İlk etkinleştirmede hesap portalındaki UUID’yi kullanın.
