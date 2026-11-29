/// Google/Facebook girişi için kimlikler. Boşsa ilgili düğme "ayarlanmadı" der.
/// googleSunucuIstemci: Google Cloud'daki Web OAuth istemci kimliği (sunucudaki EMLAKDEAL_GOOGLE_CLIENT_ID ile aynı).
const googleSunucuIstemci = '359307791628-lt02a3dv8mjuhm8hup35oou1cn60mea3.apps.googleusercontent.com';

/// Facebook düğmesi görünsün mü. 28 Kas 2026: Meta işletme doğrulaması bitene dek kapalı (uygulama Canlı değil,
/// giriş yalnız rol verilen hesaplarda çalışıyor). Açmak için true yap; SDK ve sunucu tarafı yerinde duruyor.
const facebookAcik = false;

/// Facebook uygulama kimliği; ayrıca android/app/src/main/res/values/strings.xml içinde de olmalı.
const facebookUygulamaKimligi = '4633869850195321';
