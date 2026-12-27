
import 'package:flutter/material.dart';

const Color _navy = Color(0xFF123B70);
const Color _blue = Color(0xFF168BE0);
const Color _pale = Color(0xFFF3F8FD);

class _MagazineArticle {
  final String id;
  final String category;
  final String title;
  final String subtitle;
  final String image;
  final String readTime;
  final List<String> headings;
  final List<String> paragraphs;
  final String fact;

  const _MagazineArticle({
    required this.id,
    required this.category,
    required this.title,
    required this.subtitle,
    required this.image,
    required this.readTime,
    required this.headings,
    required this.paragraphs,
    required this.fact,
  });
}


Widget _buildArticleImage(String imagePath, {required double height}) {
  final ImageProvider imageProvider = imagePath.startsWith('assets/')
      ? AssetImage(imagePath)
      : NetworkImage(imagePath);

  return Image(
    image: imageProvider,
    width: double.infinity,
    height: height,
    fit: BoxFit.cover,
    errorBuilder: (_, __, ___) => Container(
      height: height,
      color: const Color(0xFFDCEBFA),
      child: const Center(
        child: Icon(Icons.photo, color: _blue, size: 45),
      ),
    ),
  );
}

const List<_MagazineArticle> _articles = [
  _MagazineArticle(
    id: 'kota-pesisir',
    category: 'Kota',
    title: 'Balikpapan, Kota Pesisir yang Terus Berkembang',
    subtitle: 'Menyusuri identitas Balikpapan sebagai kota pesisir yang tumbuh dari sejarah, aktivitas ekonomi, dan kehidupan masyarakatnya.',
    image: 'https://images.unsplash.com/photo-1519501025264-65ba15a82390?w=1200',
    readTime: '5 menit baca',
    headings: [
      'Kota pesisir dengan banyak cerita',
      'Jejak industri dan perkembangan kota',
      'Kehidupan kota yang terus bergerak',
      'Menjelajahi Balikpapan lebih dekat',
    ],
    paragraphs: [
      'Balikpapan merupakan salah satu kota yang memiliki peran penting di Kalimantan Timur. Berada di tepi Selat Makassar, kota ini memiliki hubungan erat dengan aktivitas laut, perdagangan, dan mobilitas masyarakat. Letak geografis tersebut turut membentuk karakter Balikpapan sebagai kota pesisir yang dinamis.',
      'Sejarah Balikpapan sangat berkaitan dengan perkembangan industri minyak bumi. Aktivitas industri tersebut menjadi salah satu bagian penting dalam perjalanan kota dan ikut mendorong pertumbuhan kawasan permukiman, infrastruktur, serta kegiatan ekonomi. Seiring waktu, sektor perdagangan dan jasa juga berkembang dan menjadi bagian dari kehidupan perkotaan.',
      'Balikpapan bukan hanya tentang industri. Pasar tradisional, pusat kuliner, kawasan permukiman, pantai, dan ruang publik memperlihatkan kehidupan masyarakat yang beragam. Berbagai kegiatan ekonomi dan sosial berlangsung berdampingan, mulai dari usaha kecil hingga kegiatan perdagangan yang lebih besar.',
      'Bagi pengunjung, mengenal Balikpapan dapat dimulai dari hal sederhana: menikmati suasana pesisir, mencoba makanan khas, mengunjungi ruang publik, dan mengenal produk usaha lokal. Setiap sudut kota memiliki pengalaman tersendiri yang membuat perjalanan terasa lebih dekat dengan kehidupan masyarakatnya.',
    ],
    fact: 'Balikpapan dikenal dengan julukan Kota Minyak karena sejarah panjang perkembangan industri minyak bumi di wilayah ini.',
  ),
  _MagazineArticle(
    id: 'kuliner-pesisir',
    category: 'Kuliner',
    title: 'Cerita Kuliner Pesisir: Hasil Laut di Meja Makan',
    subtitle: 'Mengenal hasil laut yang diolah menjadi beragam hidangan dan menjadi bagian dari pengalaman kuliner kota pesisir.',
    image: 'https://images.unsplash.com/photo-1559737558-2f5a35f4523b?w=1200',
    readTime: '4 menit baca',
    headings: [
      'Laut dan bahan pangan dalam kehidupan kota',
      'Satu bahan, beragam cara pengolahan',
      'Mengenal rasa melalui bumbu',
      'Menikmati kuliner seafood dengan bijak',
    ],
    paragraphs: [
      'Kehidupan Balikpapan sebagai kota pesisir membuat hasil laut menjadi salah satu hal menarik dalam dunia kulinernya. Ikan, udang, cumi, dan kepiting dapat dijumpai dalam berbagai pilihan hidangan. Bahan-bahan tersebut hadir di pasar, rumah makan, hingga usaha kuliner skala kecil.',
      'Hasil laut dapat diolah dengan banyak cara. Ikan bisa dibakar atau digoreng, udang dapat dimasak dengan saus, sedangkan cumi sering disajikan dalam bentuk gorengan maupun tumisan. Cara pengolahan dan tingkat kematangan memberikan karakter rasa serta tekstur yang berbeda pada setiap hidangan.',
      'Bumbu juga menjadi bagian penting dalam pengalaman menikmati seafood. Sambal, rempah, saus asam manis, dan bumbu rica-rica dapat memberikan cita rasa yang beragam. Setiap penjual mungkin memiliki racikan sendiri, sehingga hidangan dengan bahan yang sama belum tentu terasa serupa.',
      'Saat memilih hidangan seafood, perhatikan kesegaran bahan, kebersihan tempat makan, dan cara penyimpanannya. Jangan ragu bertanya mengenai bahan serta tingkat kepedasan jika memiliki selera tertentu. Dengan begitu, menikmati kuliner laut bisa menjadi pengalaman yang menyenangkan.',
    ],
    fact: 'Ikan, udang, cumi, dan kepiting dapat diolah dengan teknik berbeda, seperti dibakar, digoreng, direbus, maupun ditumis.',
  ),
  _MagazineArticle(
    id: 'makanan-beragam',
    category: 'Kuliner',
    title: 'Ragam Rasa dalam Satu Kota',
    subtitle: 'Menelusuri beragam pilihan makanan yang hadir dari pertemuan budaya, kebiasaan, dan selera masyarakat Balikpapan.',
    image: 'https://images.unsplash.com/photo-1547592180-85f173990554?w=1200',
    readTime: '4 menit baca',
    headings: [
      'Pertemuan budaya dalam satu meja',
      'Dari makanan utama hingga camilan',
      'Rasa lokal yang mudah ditemukan',
      'Kuliner sebagai cara mengenal kota',
    ],
    paragraphs: [
      'Balikpapan merupakan kota dengan masyarakat yang memiliki latar belakang beragam. Pertemuan berbagai kebiasaan tersebut turut memengaruhi pilihan makanan yang tersedia. Kita dapat menemukan hidangan yang berasal dari tradisi kuliner Kalimantan maupun daerah lain di Indonesia.',
      'Pilihan makanan di Balikpapan cukup beragam. Ada nasi kuning, soto, aneka olahan ikan, ayam, mi, hingga makanan ringan yang cocok dinikmati bersama keluarga atau teman. Setiap jenis makanan menawarkan rasa, bahan, dan cara penyajian yang berbeda.',
      'Beberapa hidangan memiliki hubungan dengan kebiasaan kuliner masyarakat Banjar dan daerah lain di Kalimantan. Nasi kuning, soto Banjar, serta aneka olahan hasil laut menjadi contoh pilihan yang dapat dijumpai dalam perjalanan kuliner. Ketersediaan dan variasinya dapat berbeda di setiap tempat makan.',
      'Menjelajahi kuliner bukan hanya soal mencari makanan yang enak. Kita juga bisa mengenal cerita di balik bahan, resep keluarga, kebiasaan masyarakat, dan usaha yang menghidangkan makanan tersebut. Itulah yang membuat pengalaman kuliner menjadi bagian menarik dari perjalanan mengenal sebuah kota.',
    ],
    fact: 'Keberagaman masyarakat Balikpapan ikut menghadirkan pilihan kuliner dari berbagai tradisi daerah di Indonesia.',
  ),
  _MagazineArticle(
    id: 'wisata-pantai',
    category: 'Wisata',
    title: 'Menikmati Sisi Santai Balikpapan',
    subtitle: 'Mencari suasana santai di kawasan pesisir dan ruang terbuka sambil menikmati sisi lain Kota Balikpapan.',
    image: 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?w=1200',
    readTime: '4 menit baca',
    headings: [
      'Menikmati suasana pesisir',
      'Pilihan rekreasi bersama keluarga',
      'Menyiapkan perjalanan dengan nyaman',
      'Menjaga keindahan lingkungan',
    ],
    paragraphs: [
      'Kawasan pesisir menjadi salah satu daya tarik Balikpapan. Suasana pantai, angin laut, dan pemandangan perairan memberikan pilihan kegiatan yang berbeda dari rutinitas perkotaan. Pengunjung dapat menikmati waktu santai, berjalan-jalan, atau sekadar menikmati pemandangan.',
      'Selain pantai, ruang terbuka dan tempat rekreasi dapat menjadi pilihan untuk menghabiskan waktu bersama keluarga maupun teman. Kegiatan sederhana seperti piknik, berfoto, dan menikmati kuliner di sekitar lokasi dapat melengkapi pengalaman berkunjung.',
      'Sebelum berangkat, sebaiknya cari tahu lokasi tujuan, akses kendaraan, biaya masuk, fasilitas, serta jam operasional. Periksa pula kondisi cuaca dan informasi terbaru dari pengelola tempat wisata. Persiapan sederhana dapat membantu perjalanan menjadi lebih nyaman.',
      'Keindahan kawasan wisata perlu dijaga bersama. Hindari meninggalkan sampah, merusak fasilitas, atau mengganggu lingkungan sekitar. Jika berkunjung ke kawasan pantai, perhatikan kondisi ombak dan ikuti petunjuk keselamatan yang tersedia.',
    ],
    fact: 'Kondisi cuaca, akses, biaya masuk, dan jam operasional dapat berubah. Periksa informasi terbaru sebelum berkunjung.',
  ),
  _MagazineArticle(
    id: 'oleh-oleh',
    category: 'Oleh-oleh',
    title: 'Amplang dan Cerita Buah Tangan dari Balikpapan',
    subtitle: 'Mengenal amplang sebagai camilan berbahan ikan dan salah satu pilihan buah tangan yang banyak dikenal dari Kalimantan.',
    image: 'assets/foods/amplang_ikan.jpg',
    readTime: '3 menit baca',
    headings: [
      'Mengenal amplang lebih dekat',
      'Dari bahan ikan menjadi camilan renyah',
      'Ragam produk olahan untuk buah tangan',
      'Tips memilih oleh-oleh',
    ],
    paragraphs: [
      'Amplang merupakan camilan berbahan dasar ikan yang dikenal di Kalimantan. Bentuknya dapat beragam, mulai dari potongan kecil memanjang hingga bentuk pipih. Teksturnya yang renyah dan rasanya yang gurih membuat amplang sering dipilih sebagai teman bersantai maupun buah tangan.',
      'Secara umum, pembuatan amplang melibatkan ikan yang diolah bersama tepung dan bumbu. Adonan kemudian dibentuk dan digoreng hingga menghasilkan tekstur renyah. Jenis ikan, komposisi bahan, ukuran, dan proses pengolahan dapat memengaruhi rasa serta karakter produk.',
      'Selain amplang, berbagai produk olahan juga dapat dijadikan buah tangan, seperti abon ikan, kerupuk ikan, sambal kemasan, dan camilan berbahan hasil laut. Produk-produk tersebut memperlihatkan kreativitas pelaku usaha dalam mengolah bahan pangan menjadi makanan yang praktis untuk dinikmati atau dibawa pulang.',
      'Ketika membeli oleh-oleh, perhatikan kondisi kemasan, komposisi bahan, tanggal kedaluwarsa, dan petunjuk penyimpanan. Pilih produk yang kemasannya masih baik dan sesuai kebutuhan perjalanan. Membeli langsung dari pelaku usaha lokal juga bisa menjadi salah satu cara mengenal produk mereka lebih dekat.',
    ],
    fact: 'Amplang dikenal sebagai camilan khas Kalimantan berbahan ikan. Jenis ikan dan resep yang digunakan dapat berbeda antarprodusen.',
  ),
  _MagazineArticle(
    id: 'umkm',
    category: 'UMKM',
    title: 'Di Balik Sajian, Ada Cerita Pelaku UMKM',
    subtitle: 'Melihat proses, kreativitas, dan tantangan pelaku usaha lokal yang ikut menghidupkan dunia kuliner Balikpapan.',
    image: 'https://images.unsplash.com/photo-1556761175-b413da4baf72?w=1200',
    readTime: '4 menit baca',
    headings: [
      'UMKM sebagai bagian dari kehidupan kota',
      'Ada proses di balik setiap produk',
      'Tantangan mengembangkan usaha',
      'Cara sederhana mendukung produk lokal',
    ],
    paragraphs: [
      'Usaha mikro, kecil, dan menengah atau UMKM merupakan bagian dari kegiatan ekonomi masyarakat. Di bidang kuliner, usaha lokal hadir dalam berbagai bentuk, seperti warung makan, kedai minuman, penjual jajanan, usaha rumahan, dan produsen makanan kemasan.',
      'Di balik produk yang sampai kepada pelanggan, terdapat proses yang perlu diperhatikan. Pelaku usaha harus memilih bahan, mengolah makanan, menjaga kebersihan, mengatur persediaan, mengemas produk, dan memberikan pelayanan. Setiap proses tersebut berpengaruh terhadap kualitas dan kepuasan pelanggan.',
      'Mengembangkan usaha kuliner juga memiliki tantangan. Persaingan, perubahan harga bahan baku, promosi, pengelolaan keuangan, dan konsistensi kualitas menjadi beberapa hal yang perlu diperhatikan. Pemanfaatan teknologi digital dapat membantu pelaku usaha memperkenalkan produk dan menjangkau pelanggan lebih luas.',
      'Masyarakat dapat ikut mendukung usaha lokal dengan mencoba produknya, memberikan ulasan secara jujur, merekomendasikannya kepada teman, dan membagikan informasi usaha melalui media sosial. Dukungan sederhana tersebut dapat membantu produk lokal semakin dikenal.',
    ],
    fact: 'Membeli produk UMKM lokal merupakan salah satu cara sederhana untuk mendukung kegiatan ekonomi pelaku usaha di sekitar kita.',
  ),
];

class JelajahiBalikpapanPage extends StatefulWidget {
  final String? initialCategory;

  const JelajahiBalikpapanPage({super.key, this.initialCategory});

  @override
  State<JelajahiBalikpapanPage> createState() =>
      _JelajahiBalikpapanPageState();
}

class _JelajahiBalikpapanPageState extends State<JelajahiBalikpapanPage> {
  String selectedCategory = 'Semua';
  final Set<String> savedArticles = {};

  final List<String> categories = [
    'Semua',
    'Kota',
    'Kuliner',
    'Wisata',
    'Oleh-oleh',
    'UMKM',
  ];

  @override
  void initState() {
    super.initState();
    final value = widget.initialCategory?.toLowerCase() ?? '';
    if (value.contains('laut') || value.contains('kuliner')) {
      selectedCategory = 'Kuliner';
    } else if (value.contains('oleh')) {
      selectedCategory = 'Oleh-oleh';
    }
  }

  List<_MagazineArticle> get filteredArticles {
    if (selectedCategory == 'Semua') return _articles;
    return _articles
        .where((article) => article.category == selectedCategory)
        .toList();
  }

  void toggleSaved(String id) {
    setState(() {
      if (savedArticles.contains(id)) {
        savedArticles.remove(id);
      } else {
        savedArticles.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final articles = filteredArticles;

    return Scaffold(
      backgroundColor: _pale,
      appBar: AppBar(
        backgroundColor: _navy,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Jelajahi Balikpapan',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _buildCover()),
          SliverToBoxAdapter(child: _buildSectionTitle()),
          SliverToBoxAdapter(child: _buildCategories()),
          SliverToBoxAdapter(child: _buildQuickHighlights()),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Cerita untuk dijelajahi',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    '${articles.length} artikel',
                    style: const TextStyle(
                      color: Colors.black45,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (articles.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(25),
                child: Text('Belum ada artikel dalam kategori ini.'),
              ),
            )
          else ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 5, 18, 11),
                child: Row(
                  children: [
                    const Text(
                      'PILIHAN EDITOR',
                      style: TextStyle(
                        color: _blue,
                        fontSize: 11,
                        letterSpacing: 1.3,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(height: 1, color: Colors.blueGrey.shade100),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: _buildFeaturedArticleCard(articles.first),
            ),
            if (articles.length > 1) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 23, 18, 12),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Cerita lainnya',
                          style: TextStyle(
                            color: _navy,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Text(
                        '${articles.length - 1} artikel',
                        style: const TextStyle(
                          color: Colors.black45,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 30),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      return _buildCompactArticleCard(articles[index + 1]);
                    },
                    childCount: articles.length - 1,
                  ),
                ),
              ),
            ] else
              const SliverToBoxAdapter(
                child: SizedBox(height: 30),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildCover() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      height: 245,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(24)),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            'https://images.unsplash.com/photo-1519501025264-65ba15a82390?w=1200',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              color: _navy,
              child: const Icon(Icons.location_city,
                  color: Colors.white, size: 75),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(.08),
                  Colors.black.withOpacity(.78),
                ],
              ),
            ),
          ),
          const Positioned(
            top: 18,
            left: 18,
            child: Text(
              'PAPANRASA • LOCAL MAGAZINE',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                letterSpacing: 1.4,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const Positioned(
            left: 20,
            right: 20,
            bottom: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CERITA KOTA BALIKPAPAN',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    height: 1.05,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 9),
                Text(
                  'Mengenal kota, rasa, wisata, dan cerita lokal dalam satu tempat.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle() {
    return const Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Jelajahi lebih dekat',
            style: TextStyle(
              color: _navy,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Bukan hanya tentang makanan. Ada banyak cerita menarik dari kota ini.',
            style: TextStyle(color: Colors.black54, fontSize: 12, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildCategories() {
    return SizedBox(
      height: 54,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = categories[index];
          final selected = selectedCategory == category;
          return ChoiceChip(
            label: Text(category),
            selected: selected,
            onSelected: (_) => setState(() => selectedCategory = category),
            selectedColor: _blue,
            backgroundColor: Colors.white,
            labelStyle: TextStyle(
              color: selected ? Colors.white : _navy,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
            side: BorderSide(
              color: selected ? _blue : Colors.blueGrey.shade100,
            ),
          );
        },
      ),
    );
  }

  Widget _buildQuickHighlights() {
    final highlights = [
      {
        'icon': Icons.factory_outlined,
        'title': 'Kota Minyak',
        'description': 'Mengenal sejarah industri yang membentuk Balikpapan.',
        'color': Color(0xFFE5F2FF),
      },
      {
        'icon': Icons.waves_outlined,
        'title': 'Kota Pesisir',
        'description': 'Menikmati kehidupan dan pesona kawasan laut.',
        'color': Color(0xFFE3F7FA),
      },
      {
        'icon': Icons.storefront_outlined,
        'title': 'UMKM Lokal',
        'description': 'Mendukung cerita usaha dan produk masyarakat.',
        'color': Color(0xFFFFF1DE),
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(18, 18, 18, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Kilas Balikpapan',
                style: TextStyle(
                  color: _navy,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Tiga hal menarik untuk mengenal kota ini lebih dekat.',
                style: TextStyle(
                  color: Colors.black54,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 142,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            scrollDirection: Axis.horizontal,
            itemCount: highlights.length,
            separatorBuilder: (_, __) => const SizedBox(width: 11),
            itemBuilder: (context, index) {
              final item = highlights[index];
              return Container(
                width: 205,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.blueGrey.shade50),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(.035),
                      blurRadius: 9,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: item['color'] as Color,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        item['icon'] as IconData,
                        color: _navy,
                        size: 21,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      item['title'] as String,
                      style: const TextStyle(
                        color: _navy,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item['description'] as String,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 10,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }


  void _openArticle(_MagazineArticle article) {
    final saved = savedArticles.contains(article.id);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _MagazineArticlePage(
          article: article,
          isSaved: saved,
          onToggleSaved: () => toggleSaved(article.id),
        ),
      ),
    );
  }

  Widget _buildFeaturedArticleCard(_MagazineArticle article) {
    final saved = savedArticles.contains(article.id);

    return Container(
      margin: const EdgeInsets.fromLTRB(18, 0, 18, 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(23),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.06),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(23),
            ),
            child: Stack(
              children: [
                _buildArticleImage(article.image, height: 215),
                Positioned(
                  left: 13,
                  top: 13,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: _blue,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'EDITOR\'S PICK',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 9,
                  top: 8,
                  child: IconButton(
                    onPressed: () => toggleSaved(article.id),
                    icon: Icon(
                      saved ? Icons.bookmark : Icons.bookmark_border,
                      color: Colors.white,
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black.withOpacity(.4),
                    ),
                  ),
                ),
                Positioned(
                  left: 14,
                  bottom: 13,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _navy.withOpacity(.88),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Text(
                      article.category.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: () => _openArticle(article),
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(23),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(17, 16, 17, 17),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article.title,
                    style: const TextStyle(
                      color: _navy,
                      fontSize: 20,
                      height: 1.25,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    article.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.black54,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      const Icon(Icons.menu_book, color: _blue, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        article.readTime,
                        style: const TextStyle(
                          color: _blue,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      const Text(
                        'Baca cerita',
                        style: TextStyle(
                          color: _blue,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Icon(Icons.arrow_forward, color: _blue, size: 16),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactArticleCard(_MagazineArticle article) {
    final saved = savedArticles.contains(article.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: Colors.blueGrey.shade50),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.035),
            blurRadius: 9,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => _openArticle(article),
        borderRadius: BorderRadius.circular(13),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: SizedBox(
                width: 108,
                height: 116,
                child: _buildArticleImage(article.image, height: 116),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          article.category.toUpperCase(),
                          style: const TextStyle(
                            color: _blue,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: .7,
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints(
                          minWidth: 30,
                          minHeight: 30,
                        ),
                        padding: EdgeInsets.zero,
                        onPressed: () => toggleSaved(article.id),
                        icon: Icon(
                          saved ? Icons.bookmark : Icons.bookmark_border,
                          color: saved ? _blue : Colors.black38,
                          size: 19,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    article.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _navy,
                      fontSize: 13,
                      height: 1.3,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    article.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.black54,
                      fontSize: 10,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      const Icon(
                        Icons.menu_book_outlined,
                        color: _blue,
                        size: 13,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          article.readTime,
                          style: const TextStyle(
                            color: _blue,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward,
                        color: _blue,
                        size: 15,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildArticleCard(_MagazineArticle article) {
    final saved = savedArticles.contains(article.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.045),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
            child: Stack(
              children: [
                _buildArticleImage(article.image, height: 175),
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _navy.withOpacity(.9),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      article.category.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 7,
                  right: 7,
                  child: IconButton(
                    onPressed: () => toggleSaved(article.id),
                    icon: Icon(
                      saved ? Icons.bookmark : Icons.bookmark_border,
                      color: Colors.white,
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black.withOpacity(.35),
                    ),
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(19),
            ),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => _MagazineArticlePage(
                  article: article,
                  isSaved: saved,
                  onToggleSaved: () => toggleSaved(article.id),
                ),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article.title,
                    style: const TextStyle(
                      color: _navy,
                      fontSize: 17,
                      height: 1.3,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    article.subtitle,
                    style: const TextStyle(
                      color: Colors.black54,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 13),
                  Row(
                    children: [
                      const Icon(Icons.menu_book, color: _blue, size: 16),
                      const SizedBox(width: 5),
                      Text(
                        article.readTime,
                        style: const TextStyle(
                          color: _blue,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      const Text(
                        'Baca artikel',
                        style: TextStyle(
                          color: _blue,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.arrow_forward,
                          color: _blue, size: 15),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MagazineArticlePage extends StatefulWidget {
  final _MagazineArticle article;
  final bool isSaved;
  final VoidCallback onToggleSaved;

  const _MagazineArticlePage({
    required this.article,
    required this.isSaved,
    required this.onToggleSaved,
  });

  @override
  State<_MagazineArticlePage> createState() => _MagazineArticlePageState();
}

class _MagazineArticlePageState extends State<_MagazineArticlePage> {
  late bool saved;

  @override
  void initState() {
    super.initState();
    saved = widget.isSaved;
  }

  @override
  Widget build(BuildContext context) {
    final article = widget.article;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: _navy,
        foregroundColor: Colors.white,
        title: const Text('Baca Cerita'),
        actions: [
          IconButton(
            tooltip: 'Simpan artikel',
            onPressed: () {
              widget.onToggleSaved();
              setState(() => saved = !saved);
            },
            icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildArticleImage(article.image, height: 245),
            Padding(
              padding: const EdgeInsets.fromLTRB(21, 22, 21, 35),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${article.category.toUpperCase()}  •  ${article.readTime.toUpperCase()}',
                    style: const TextStyle(
                      color: _blue,
                      fontSize: 10,
                      letterSpacing: 1,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    article.title,
                    style: const TextStyle(
                      color: _navy,
                      fontSize: 27,
                      height: 1.2,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    article.subtitle,
                    style: const TextStyle(
                      color: Colors.black54,
                      fontSize: 15,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 25),
                  for (int i = 0; i < article.paragraphs.length; i++) ...[
                    Text(
                      article.headings[i],
                      style: const TextStyle(
                        color: _navy,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      article.paragraphs[i],
                      textAlign: TextAlign.justify,
                      style: const TextStyle(
                        color: Color(0xFF455468),
                        fontSize: 14,
                        height: 1.85,
                      ),
                    ),
                    const SizedBox(height: 22),
                  ],
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(17),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF5FF),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.lightbulb_outline,
                                color: _blue, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'TAHUKAH KAMU?',
                              style: TextStyle(
                                color: _navy,
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                                letterSpacing: .8,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 9),
                        Text(
                          article.fact,
                          style: const TextStyle(
                            color: _navy,
                            fontSize: 13,
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 25),
                  const Text(
                    'Terus jelajahi cerita lokal bersama PapanRasa.',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Temukan berbagai pilihan makanan dan produk UMKM lokal melalui halaman beranda PapanRasa.',
                    style: TextStyle(
                      color: Colors.black54,
                      fontSize: 13,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
