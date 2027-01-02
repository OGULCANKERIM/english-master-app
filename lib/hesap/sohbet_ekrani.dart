import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'giris_ekrani.dart';
import 'hesap_servisi.dart';
import 'mesaj_servisi.dart';
import 'sohbet/mesaj_balonu.dart';
import 'sohbet/sohbet_kaynagi.dart';
import 'sohbet/sohbet_mantigi.dart';

// ==========================================
// SOHBET EKRANI (öğrenci ↔ eğitmen)
// ==========================================

class SohbetEkrani extends StatefulWidget {
  const SohbetEkrani({
    super.key,
    required this.ogrenciId,
    required this.egitmenId,
    required this.karsiAd,
    this.karsiSeviye,
    this.kaynak,
    this.baglantiAc = baglantiyiDisaridaAc,
  });

  final String ogrenciId;
  final String egitmenId;

  /// Karşı tarafın adı (başlıkta gösterilir).
  final String karsiAd;

  /// Karşı taraf öğrenciyse seviyesi (ör. "B1"); başlığın altında gösterilir. Eğitmen
  /// kendi öğrencisinin sohbetini açarken verir; öğrenci tarafında verilmez.
  final String? karsiSeviye;

  /// Veri kaynağı. Verilmezse Firestore kullanılır; testte sahtesi verilir.
  final SohbetKaynagi? kaynak;

  /// Mesajdaki bağlantıyı açan işlev; testte sahtesi verilir.
  final BaglantiAcici baglantiAc;

  @override
  State<SohbetEkrani> createState() => _SohbetEkraniState();
}

class _SohbetEkraniState extends State<SohbetEkrani> with WidgetsBindingObserver {
  final _metin = TextEditingController();
  late final SohbetKaynagi _kaynak =
      widget.kaynak ?? FirestoreSohbetKaynagi(ogrenciId: widget.ogrenciId, egitmenId: widget.egitmenId);
  late final String? _ben = _kaynak.ben;

  StreamSubscription<Sohbet?>? _sohbetAboneligi;
  StreamSubscription<List<Mesaj>>? _mesajAboneligi;
  Sohbet? _sohbet;

  /// Ekrandaki mesajlar, en yenisi başta; henüz yüklenmediyse null.
  List<Mesaj>? _mesajlar;
  Object? _hata;

  bool _dahaEskiVar = false;
  bool _eskilerBitti = false;
  bool _eskiYukleniyor = false;

  AppLifecycleState? _yasamDongusu = WidgetsBinding.instance.lifecycleState;
  bool _rotaUstte = true;
  bool _okunduSuruyor = false;

  /// Okundu yazması sürerken yeni okunmamış geldi; yazma bitince bir kez daha denenir.
  bool _okunduYeniden = false;

  /// Sunucu okundu yazmasını reddetti (sohbet kapalı); yeniden denenmez.
  bool _okunduKapali = false;

  /// Okundu yazması bu sayaç değerinde başarısız oldu; sayaç değişene ya da ekran
  /// yeniden öne gelene kadar aynı değer için yeniden denenmez.
  int? _basarisizSayac;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _mesajlariDinle();
    try {
      _sohbetAboneligi = _kaynak.sohbetiIzle().listen(
        (sohbet) {
          if (!mounted) return;
          setState(() => _sohbet = sohbet);
          _okunduyuDene();
        },
        onError: (Object _) {},
      );
    } catch (_) {
      // Giriş yoksa mesaj akışı zaten hatayı gösterir.
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Üste başka sayfa ya da pencere açılınca/kapanınca yeniden çağrılır.
    _rotaUstte = ModalRoute.of(context)?.isCurrent ?? true;
    _okunduyuDene();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _yasamDongusu = state;
    if (state == AppLifecycleState.resumed) {
      _basarisizSayac = null;
      _okunduyuDene();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_sohbetAboneligi?.cancel());
    unawaited(_mesajAboneligi?.cancel());
    _metin.dispose();
    super.dispose();
  }

  /// Gelen mesajları okundu işaretler; yalnızca ekran gerçekten kullanıcının önündeyken.
  void _okunduyuDene() {
    if (!mounted || _okunduKapali) return;
    final sayac = _sohbet?.okunmamis(_ben) ?? 0;
    if (sayac <= 0 || sayac == _basarisizSayac) return;
    // Bağlantı yokken sayaç bayattır: o an yazılan sıfır, bağlantı gelince henüz görülmemiş
    // mesajları da okundu yapar. Sunucudan gelen görüntü beklenir.
    if (_sohbet?.onbellekten ?? false) return;
    if (!okunduSayilirMi(yasamDongusu: _yasamDongusu, rotaUstte: _rotaUstte)) return;
    if (_okunduSuruyor) {
      _okunduYeniden = true;
      return;
    }
    _okunduSuruyor = true;
    _okunduYeniden = false;
    unawaited(
      _kaynak.okunduIsaretle().then<void>(
        (_) {
          _okunduSuruyor = false;
          _basarisizSayac = null;
          // Yazma sürerken yeni mesaj geldiyse o da okunsun (bir kez; döngüye girmez).
          if (_okunduYeniden) _okunduyuDene();
        },
        onError: (Object hata) {
          _okunduSuruyor = false;
          if (hata is FirebaseException && hata.code == 'permission-denied') {
            _okunduKapali = true;
          } else {
            _basarisizSayac = sayac;
          }
        },
      ),
    );
  }

  void _mesajlariDinle() {
    unawaited(_mesajAboneligi?.cancel());
    _mesajAboneligi = null;
    try {
      _mesajAboneligi = _kaynak.mesajlariIzle().listen(
        (canli) {
          if (!mounted) return;
          setState(() {
            _hata = null;
            _mesajlar = mesajlariBirlestir(canli: canli, onceki: _mesajlar ?? const []);
            if (!_eskilerBitti && canli.length >= canliMesajSiniri) _dahaEskiVar = true;
          });
        },
        onError: (Object hata) {
          if (mounted) setState(() => _hata = hata);
        },
      );
    } catch (hata) {
      _hata = hata;
    }
  }

  void _tekrarDene() {
    setState(() {
      _hata = null;
      _mesajlariDinle();
    });
  }

  Future<void> _eskileriYukle() async {
    final mesajlar = _mesajlar;
    if (_eskiYukleniyor || mesajlar == null) return;
    final onceki = enEskiZaman(mesajlar);
    if (onceki == null) return;
    final mesajci = ScaffoldMessenger.of(context);
    setState(() => _eskiYukleniyor = true);
    try {
      final eski = await _kaynak.eskiMesajlariGetir(onceki, eskiMesajSayfasi);
      if (!mounted) return;
      setState(() {
        final bilinen = {for (final mesaj in _mesajlar ?? const <Mesaj>[]) mesaj.id};
        _mesajlar = [
          ...?_mesajlar,
          for (final mesaj in eski)
            if (!bilinen.contains(mesaj.id)) mesaj,
        ];
        if (eski.length < eskiMesajSayfasi) {
          _eskilerBitti = true;
          _dahaEskiVar = false;
        }
      });
    } catch (hata) {
      mesajci
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Eski mesajlar yüklenemedi. ${HesapServisi.hataMesaji(hata)}')),
        );
    } finally {
      if (mounted) setState(() => _eskiYukleniyor = false);
    }
  }

  void _gonder() {
    final metin = _metin.text.trim();
    if (metin.isEmpty) return;
    final mesajci = ScaffoldMessenger.of(context);
    void hataGoster(Object hata) {
      // Yazılan metin kaybolmasın: kutuya geri konur.
      if (mounted) {
        final geri = geriKonacakMetin(gonderilemeyen: metin, kutudaki: _metin.text);
        if (geri != null) {
          _metin.value = TextEditingValue(text: geri, selection: TextSelection.collapsed(offset: geri.length));
        }
      }
      final kapali = hata is FirebaseException && hata.code == 'permission-denied';
      mesajci
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              kapali
                  ? 'Mesaj gönderilemedi: bu sohbet artık kapalı.'
                  : 'Mesaj gönderilemedi. ${HesapServisi.hataMesaji(hata)}',
            ),
          ),
        );
    }

    try {
      // Beklenmez: mesaj yerel olarak hemen listede görünür, çevrimdışıysa
      // bağlantı gelince gönderilir.
      unawaited(_kaynak.gonder(metin).catchError(hataGoster));
      _metin.clear();
    } catch (hata) {
      hataGoster(hata);
    }
  }

  Widget _liste() {
    final hata = _hata;
    if (hata != null) {
      return HesapBilgi(
        ikon: Icons.error_outline_rounded,
        mesaj: 'Mesajlar yüklenemedi.\n${HesapServisi.hataMesaji(hata)}',
        dugmeler: [
          HesapDugmesi(etiket: 'Tekrar dene', ikon: Icons.refresh_rounded, onPressed: _tekrarDene),
        ],
      );
    }
    final mesajlar = _mesajlar;
    if (mesajlar == null) return const HesapYukleniyor();
    if (mesajlar.isEmpty) {
      return const HesapBilgi(
        ikon: Icons.chat_bubble_outline_rounded,
        mesaj: 'Henüz mesaj yok.\nİlk mesajı sen yaz.',
      );
    }
    final simdi = DateTime.now();
    final sonMesajim = sonMesajimKimligi(mesajlar, _ben);
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      itemCount: mesajlar.length + (_dahaEskiVar ? 1 : 0),
      itemBuilder: (context, sira) {
        if (sira == mesajlar.length) return _eskiDugmesi();
        final mesaj = mesajlar[sira];
        // Öncesi henüz yüklenmemiş en eski mesajın gününü yazmak yanıltır: o günün
        // daha eski mesajları olabilir; ayırıcı eskiler yüklenince yerine oturur.
        final enUstte = sira == mesajlar.length - 1;
        final ayirici = gunAyiricisiGerekir(mesajlar, sira, simdi) && !(enUstte && _dahaEskiVar);
        return Column(
          key: ValueKey(mesaj.id),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (ayirici) GunAyirici(etiket: gunEtiketi(mesaj.zaman ?? simdi, simdi)),
            MesajBalonu(
              mesaj: mesaj,
              benim: mesaj.gonderen == _ben,
              goruldu: mesaj.id == sonMesajim && gorulduMu(sohbet: _sohbet, ben: _ben, sonMesajim: mesaj),
              baglantiAc: widget.baglantiAc,
            ),
          ],
        );
      },
    );
  }

  Widget _eskiDugmesi() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Center(
        child: _eskiYukleniyor
            ? const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                ),
              )
            : TextButton.icon(
                onPressed: () => unawaited(_eskileriYukle()),
                icon: const Icon(Icons.history_rounded, color: Colors.white70, size: 18),
                label: Text('Daha eski mesajlar', style: hesapYazi(boyut: 13, renk: Colors.white70)),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final seviye = widget.karsiSeviye?.trim() ?? '';
    return HesapSayfasi(
      baslik: widget.karsiAd,
      child: Column(
        children: [
          if (seviye.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Seviye: $seviye', style: hesapYazi(boyut: 13, renk: Colors.white70)),
              ),
            ),
          Expanded(child: _liste()),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 12, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _metin,
                    style: hesapYazi(boyut: 15),
                    minLines: 1,
                    maxLines: 4,
                    maxLength: mesajUzunlukSiniri,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: hesapAlanDekoru('Mesaj yaz').copyWith(
                      counterText: '',
                      floatingLabelBehavior: FloatingLabelBehavior.never,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: 'Gönder',
                  onPressed: _gonder,
                  style: IconButton.styleFrom(
                    backgroundColor: hesapVurgu,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(52, 52),
                  ),
                  icon: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// OKUNMAMIŞ MESAJ NOKTASI (ana menü kartı için)
// ==========================================

/// Okunmamış mesaj varsa kırmızı nokta, yoksa hiçbir şey göstermez.
class OkunmamisNoktasi extends StatefulWidget {
  const OkunmamisNoktasi({super.key, this.sayi});

  /// Okunmamış mesaj sayısı. Verilmezse [MesajServisi.okunmamisSayisiniIzle] dinlenir.
  final Stream<int>? sayi;

  @override
  State<OkunmamisNoktasi> createState() => _OkunmamisNoktasiState();
}

class _OkunmamisNoktasiState extends State<OkunmamisNoktasi> {
  late Stream<int> _sayi = widget.sayi ?? MesajServisi.okunmamisSayisiniIzle();

  @override
  void didUpdateWidget(OkunmamisNoktasi eski) {
    super.didUpdateWidget(eski);
    if (widget.sayi != eski.sayi) {
      _sayi = widget.sayi ?? MesajServisi.okunmamisSayisiniIzle();
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: _sayi,
      builder: (context, anlik) {
        if ((anlik.data ?? 0) <= 0) return const SizedBox.shrink();
        return Semantics(
          label: 'Okunmamış mesaj var',
          child: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: Colors.redAccent,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
          ),
        );
      },
    );
  }
}
