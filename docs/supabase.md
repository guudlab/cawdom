# GUUDLAB ID (Supabase) kurulumu

Cawdom'un giriş sistemi ve bulut kaydı Supabase üzerinde çalışır. Kendi sunucumuz
gelene kadar geçicidir; sonra Nakama Supabase oturumunu "custom auth" ile kabul
eder ve hesaplar aynen kalır (tasarım: ilk açılış belgesi, 2026-12-09).

Adres girilmemişse (`game/data/supabase.json` boş) oyun yine çalışır: misafir
hesap ve takma ad yalnızca telefonda tutulur, e-posta girişi "henüz bağlı değil"
der. Adres girildikten sonraki ilk açılışta misafir hesap buluta taşınır.

## 1. Projeyi aç

1. https://supabase.com adresinde ücretsiz hesap aç, **New project** de.
2. Ad: `guudlab-id`. Bölge: **Central EU (Frankfurt)** (Türkiye'ye en yakın).
3. Veritabanı şifresini kendine sakla. Kimseyle paylaşma, repoya yazma.

## 2. Veritabanını kur

1. Sol menüde **SQL Editor** > **New query**.
2. `supabase/migrations/20261209000000_guudlab_id.sql` dosyasının tamamını yapıştır, **Run**.
3. "Success" görmelisin. Tablolar: `profiles` (takma ad + etiket), `progress` (kayıt).

## 3. Giriş ayarları

**Authentication > Sign In / Providers**:

- **Allow anonymous sign-ins**: AÇ ("Giriş yapmadan oyna" bunu kullanır).
- **Email** sağlayıcısı açık kalsın. **Email OTP Length**: 6.
- **Confirm email** açık kalabilir.

**Authentication > Emails > Templates**: e-postada bağlantı yerine kod gitsin.
Hazır şablonlar `supabase/templates/` klasöründe; her birinin HTML'ini ilgili
şablonun **Message body** kutusuna yapıştır:

| Supabase şablonu | Dosya | Konu (Subject) |
|---|---|---|
| Magic Link | `magic_link.html` | `Cawdom giriş kodun: {{ .Token }}` |
| Confirm signup | `confirm_signup.html` | `Cawdom'a hoş geldin: {{ .Token }}` |
| Change Email Address | `email_change.html` | `Hesabını bağla: {{ .Token }}` |

Not: Supabase'in hazır e-posta göndericisi saatte birkaç e-posta gönderir ve
yalnızca projenin ekip üyelerine (yani sana) gönderir. Oyuncular gelmeden önce
**Authentication > Emails > SMTP Settings** ile kendi göndericimizi bağlamalıyız
(ör. Resend; ücretsiz katman yeter).

## 4. Anahtarı oyuna ver

**Project Settings > API Keys**:

- **Project URL** (ör. `https://abcd1234.supabase.co`)
- **Publishable key** (`sb_publishable_...`) ya da eski adıyla **anon public** anahtarı

Bu ikisini Claude'a gönder ya da `game/data/supabase.json` dosyasına yaz:

```json
{"url": "https://abcd1234.supabase.co", "anon_key": "sb_publishable_..."}
```

Bu anahtar gizli değildir: her telefonda bulunur, yetkiyi veritabanı kuralları
verir. **`service_role` / `secret` anahtarını ASLA paylaşma, repoya yazma.** Repo
herkese açık.

## Nasıl çalışır

- Oyuncu yalnızca kendi satırlarını okuyabilir (RLS). Kimse tabloya doğrudan
  yazamaz; yazma yalnızca fonksiyonlarla olur:
  - `claim_nickname`: adı denetler (3-12 harf, küfür süzgeci), etiketi verir. İlk
    ad değişikliği ücretsiz, sonrası `name_change_used`.
  - `push_progress`: telefondaki kaydı (TestSave) yazar. Eski kopya yenisini
    ezemez (`stale`), altın/kupa artışı tavanlıdır (`too_much`).
  - `get_my_account`: ad, etiket ve kayıt.
  - `delete_my_account`: hesabı ve kaydı siler (App Store kuralı).
- PLACEHOLDER: Av telefonda simüle edildiği için ilerlemeyi telefon bildiriyor.
  Tavanlar kaba hileyi sınırlar; tam koruma Godot sunucusu barındırılınca gelir.
- Oyun tarafı: `game/backend/supabase_client.gd` (REST), `game/backend/account.gd`
  (Account autoload), ekranlar `game/ui/onboarding/`.

## Henüz olmayanlar

- **Google ile giriş**: Google Cloud'da OAuth istemcisi gerekir (4. parça).
- **Apple ile giriş**: ücretli Apple Developer hesabı ve imzalı uygulama gerekir;
  Sideloadly ile kurulan imzasız .ipa'da çalışmaz. App Store'a çıkarken zorunlu.
