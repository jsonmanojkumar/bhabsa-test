import '../../../shared/style/app_colors.dart';
import '../../../shared/style/workspace_palette.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class NewHomeView extends StatefulWidget {
  const NewHomeView({super.key});

  @override
  State<NewHomeView> createState() => _NewHomeViewState();
}

class _NewHomeViewState extends State<NewHomeView> {
  static const _forest = Color(0xFF101A33);
  static const _leaf = Color(0xFFC62828);
  static const _cream = Color(0xFFFFF5F5);
  static const _earth = Color(0xFFB71C1C);
  static const _whatsAppNumber = '919897402339';
  static const _phoneNumbers = ['9897402339', '9759369274'];
  static const _products = <_Product>[
    _Product(
      name: 'Multani Mitti Powder',
      description:
          'Finely ground natural clay, traditionally used in simple skincare routines.',
      imageAsset: 'assets/images/multani-mitti.jpeg',
      icon: Icons.spa_outlined,
      color: Color(0xFFC62828),
      tag: 'Natural care',
    ),
    _Product(
      name: 'Chulhe Ki Rakh',
      description:
          'Traditional wood ash, carefully collected for time-honoured home uses.',
      imageAsset: 'assets/images/wood-ash.jpg',
      icon: Icons.local_fire_department_outlined,
      color: Color(0xFF8F1D2C),
      tag: 'Traditional',
    ),
    _Product(
      name: 'Desi Cow Uple',
      description:
          'Traditional cow dung cakes, prepared for customary household use.',
      imageAsset: 'assets/images/uple.jpg',
      icon: Icons.wb_sunny_outlined,
      color: Color(0xFFB71C1C),
      tag: 'Village made',
    ),
    _Product(
      name: 'Multani Mitti Solid',
      description:
          'Natural Multani mitti in solid form, ready for your preferred use.',
      imageAsset: 'assets/images/mitti-solid.jpg',
      icon: Icons.landscape_outlined,
      color: Color(0xFF24375B),
      tag: 'Pure earth',
    ),
    _Product(
      name: 'Neem Powder',
      description:
          'Finely milled neem leaf powder, a familiar ingredient in traditional care.',
      imageAsset: 'assets/images/neem.jpeg',
      icon: Icons.eco_outlined,
      color: Color(0xFF9E2638),
      tag: 'Plant based',
    ),
  ];
  static const _comingSoonProducts = <_Product>[
    _Product(
      name: 'Almonds',
      description: 'Premium almonds are coming soon.',
      imageAsset: 'assets/images/almond.webp',
      icon: Icons.spa_outlined,
      color: Color(0xFFC62828),
      tag: 'DRY FRUIT',
    ),
    _Product(
      name: 'Cashews',
      description: 'Carefully selected cashews are coming soon.',
      imageAsset: 'assets/images/kaju.jpeg',
      icon: Icons.spa_outlined,
      color: Color(0xFF8F1D2C),
      tag: 'DRY FRUIT',
    ),
    _Product(
      name: 'Raisins',
      description: 'Naturally sweet raisins are coming soon.',
      imageAsset: 'assets/images/kismis.jpeg',
      icon: Icons.spa_outlined,
      color: Color(0xFFB71C1C),
      tag: 'DRY FRUIT',
    ),
    _Product(
      name: 'Walnuts',
      description: 'Wholesome walnuts are coming soon.',
      imageAsset: 'assets/images/wellnut.jpeg',
      icon: Icons.spa_outlined,
      color: Color(0xFF24375B),
      tag: 'DRY FRUIT',
    ),
  ];

  static const _slides = <_HeroSlide>[
    _HeroSlide(
      eyebrow: 'ROOTED IN THE VILLAGE',
      title: 'Nature’s goodness,\nfrom our home to yours.',
      subtitle:
          'Discover thoughtfully prepared traditional products from Bhabsa, Saharanpur.',
      imageAsset: 'assets/images/multani-mitti.jpeg',
      icon: Icons.grass_rounded,
    ),
    _HeroSlide(
      eyebrow: 'SIMPLE. NATURAL. TIMELESS.',
      title: 'Everyday essentials,\ninspired by tradition.',
      subtitle:
          'Explore Multani mitti, neem powder, wood ash and more from our collection.',
      imageAsset: 'assets/images/neem.jpeg',
      icon: Icons.spa_outlined,
    ),
    _HeroSlide(
      eyebrow: 'MADE WITH CARE',
      title: 'A little closer\nto the earth.',
      subtitle:
          'Connect with our team for product information and enquiries on WhatsApp.',
      imageAsset: 'assets/images/uple.jpg',
      icon: Icons.volunteer_activism_outlined,
    ),
  ];

  final _pageController = PageController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _messageController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final _sectionKeys = <String, GlobalKey>{
    'Products': GlobalKey(),
    'About': GlobalKey(),
    'Contact': GlobalKey(),
  };
  String? _selectedProduct;
  int _currentSlide = 0;
  bool _isSending = false;
  Timer? _slideTimer;

  @override
  void initState() {
    super.initState();
    _slideTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_pageController.hasClients || !mounted) return;
      _pageController.nextPage(
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _slideTimer?.cancel();
    _pageController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _scrollTo(String section) async {
    final key = _sectionKeys[section];
    final context = key?.currentContext;
    if (context == null) return;
    await Scrollable.ensureVisible(
      context,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOut,
      alignment: 0.04,
    );
  }

  Future<void> _sendWhatsAppMessage() async {
    if (_isSending || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSending = true);

    final message = [
      'Hello Bhabsa Enterprises,',
      '',
      'I would like to enquire about: ${_selectedProduct ?? 'General enquiry'}',
      'Name: ${_nameController.text.trim()}',
      'Phone: ${_phoneController.text.trim()}',
      if (_messageController.text.trim().isNotEmpty)
        'Message: ${_messageController.text.trim()}',
    ].join('\n');
    final uri = Uri.parse(
      'https://wa.me/$_whatsAppNumber?text=${Uri.encodeComponent(message)}',
    );

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        _showMessage('Could not open WhatsApp. Please call us directly.');
      }
    } catch (error) {
      if (mounted) {
        _showMessage('Could not open WhatsApp: $error');
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _openLink(Uri uri) async {
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) _showMessage('Could not open this link.');
    } catch (error) {
      if (mounted) _showMessage('Could not open this link: $error');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WorkspacePalette.canvas(context, Colors.white),
      body: SelectionArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _header()),
            SliverToBoxAdapter(child: _heroSlider()),
            SliverToBoxAdapter(
              child: _productsSection(_sectionKeys['Products']!),
            ),
            SliverToBoxAdapter(child: _aboutSection(_sectionKeys['About']!)),
            SliverToBoxAdapter(
              child: _contactSection(_sectionKeys['Contact']!),
            ),
            SliverToBoxAdapter(child: _footer()),
          ],
        ),
      ),
    );
  }

  Widget _header() => LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 900;
          return Container(
            padding: EdgeInsets.symmetric(
              horizontal: constraints.maxWidth < 900 ? 20 : 48,
              vertical: 14,
            ),
            decoration: BoxDecoration(
              color: WorkspacePalette.surface(context, Colors.white),
              border: Border(
                  bottom: BorderSide(
                      color: WorkspacePalette.outline(
                          context, Color(0xFFF0DADA)))),
            ),
            child: Row(
              children: [
                _brand(),
                const Spacer(),
                if (!compact) ...[
                  _navButton('Products'),
                  _navButton('About'),
                  _navButton('Contact'),
                  const SizedBox(width: 14),
                  _whatsAppButton(compact: false),
                ] else
                  PopupMenuButton<String>(
                    tooltip: 'Open menu',
                    icon: const Icon(Icons.menu_rounded, color: _forest),
                    onSelected: (value) {
                      if (value == 'WhatsApp') {
                        _openLink(Uri.parse('https://wa.me/$_whatsAppNumber'));
                      } else {
                        _scrollTo(value);
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(value: 'Products', child: Text('Products')),
                      PopupMenuItem(value: 'About', child: Text('About')),
                      PopupMenuItem(value: 'Contact', child: Text('Contact')),
                      PopupMenuItem(value: 'WhatsApp', child: Text('WhatsApp')),
                    ],
                  ),
              ],
            ),
          );
        },
      );

  Widget _brand() => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/logo/logo-400x180.png',
            width: 116,
            height: 48,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 7),
          const Text(
            'ENTERPRISES',
            style: TextStyle(
              color: _leaf,
              fontSize: 12,
              letterSpacing: 1.6,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      );

  Widget _navButton(String label) => TextButton(
        onPressed: () => _scrollTo(label),
        style: TextButton.styleFrom(
          foregroundColor: _forest,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      );

  Widget _whatsAppButton({required bool compact}) => FilledButton.icon(
        onPressed: () => _openLink(Uri.parse('https://wa.me/$_whatsAppNumber')),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.buttonColor,
          foregroundColor: Colors.white,
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 14 : 18,
            vertical: 13,
          ),
        ),
        icon: const Icon(Icons.chat_outlined, size: 18),
        label: const Text('WhatsApp us'),
      );

  Widget _heroSlider() => LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 900;
          return Container(
            margin: EdgeInsets.fromLTRB(
              compact ? 16 : 40,
              22,
              compact ? 16 : 40,
              0,
            ),
            height: compact ? 460 : 430,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: _forest,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(
                    _slides[_currentSlide].imageAsset,
                    fit: BoxFit.cover,
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          _forest.withValues(alpha: .96),
                          _forest.withValues(alpha: .84),
                          _forest.withValues(alpha: .40),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: compact ? -90 : 38,
                  top: compact ? 110 : 36,
                  bottom: compact ? -80 : 24,
                  child: _heroArtwork(
                    size: compact ? 290 : 370,
                    icon: _slides[_currentSlide].icon,
                  ),
                ),
                PageView.builder(
                  controller: _pageController,
                  itemCount: _slides.length,
                  onPageChanged: (index) =>
                      setState(() => _currentSlide = index),
                  itemBuilder: (context, index) => _heroContent(
                    _slides[index],
                    compact: compact,
                  ),
                ),
                Positioned(
                  left: 28,
                  right: 28,
                  bottom: 22,
                  child: Row(
                    children: [
                      ...List.generate(
                        _slides.length,
                        (index) => GestureDetector(
                          onTap: () => _pageController.animateToPage(
                            index,
                            duration: const Duration(milliseconds: 350),
                            curve: Curves.easeOut,
                          ),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: _currentSlide == index ? 26 : 8,
                            height: 8,
                            margin: const EdgeInsets.only(right: 7),
                            decoration: BoxDecoration(
                              color: _currentSlide == index
                                  ? _leaf
                                  : Colors.white54,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      _slideArrow(
                        icon: Icons.arrow_back_rounded,
                        onTap: () => _pageController.previousPage(
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOut,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _slideArrow(
                        icon: Icons.arrow_forward_rounded,
                        onTap: () => _pageController.nextPage(
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOut,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      );

  Widget _heroContent(_HeroSlide slide, {required bool compact}) => Padding(
        padding: EdgeInsets.fromLTRB(
          compact ? 22 : 64,
          compact ? 12 : 42,
          22,
          compact ? 28 : 72,
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: compact ? 410 : 570),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  slide.eyebrow,
                  style: const TextStyle(
                    color: _leaf,
                    fontSize: 11,
                    letterSpacing: 2.1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: compact ? 10 : 15),
                Text(
                  slide.title,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: compact ? 28 : 50,
                    height: 1.12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: compact ? 10 : 15),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: Text(
                    slide.subtitle,
                    style: TextStyle(
                      color: Color(0xFFE1E6F0),
                      fontSize: compact ? 13 : 15,
                      height: 1.6,
                    ),
                  ),
                ),
                SizedBox(height: compact ? 16 : 23),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton(
                      onPressed: () => _scrollTo('Products'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.buttonColor,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: compact ? 11 : 15,
                        ),
                      ),
                      child: const Text(
                        'Explore products',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _openLink(
                          Uri.parse('https://wa.me/$_whatsAppNumber')),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white54),
                        padding: EdgeInsets.symmetric(
                          horizontal: 17,
                          vertical: compact ? 10 : 14,
                        ),
                      ),
                      icon: const Icon(Icons.chat_outlined, size: 17),
                      label: const Text('Talk to us'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );

  Widget _heroArtwork({required double size, required IconData icon}) =>
      Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.045),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Center(
          child: Container(
            width: size * .72,
            height: size * .72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _leaf.withValues(alpha: 0.13),
            ),
            child: Icon(
              icon,
              size: size * .34,
              color: _leaf,
            ),
          ),
        ),
      );

  Widget _slideArrow({required IconData icon, required VoidCallback onTap}) =>
      IconButton(
        onPressed: onTap,
        tooltip:
            icon == Icons.arrow_back_rounded ? 'Previous slide' : 'Next slide',
        style: IconButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: Colors.white.withValues(alpha: .12),
        ),
        icon: Icon(icon, size: 19),
      );

  Widget _productsSection(GlobalKey key) => Container(
        key: key,
        padding: const EdgeInsets.fromLTRB(22, 76, 22, 76),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Column(
              children: [
                const _SectionHeading(
                  eyebrow: 'OUR COLLECTION',
                  title: 'Traditional essentials, thoughtfully prepared',
                  subtitle:
                      'Explore our range of familiar, nature-inspired products from Bhabsa.',
                ),
                const SizedBox(height: 34),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final count = constraints.maxWidth >= 1000
                        ? 3
                        : constraints.maxWidth >= 620
                            ? 2
                            : 1;
                    final ratio = count == 1 ? 0.9 : 1.02;
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _products.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: count,
                        crossAxisSpacing: 18,
                        mainAxisSpacing: 18,
                        childAspectRatio: ratio,
                      ),
                      itemBuilder: (context, index) =>
                          _productCard(_products[index]),
                    );
                  },
                ),
                const SizedBox(height: 26),
                _comingSoonPanel(),
              ],
            ),
          ),
        ),
      );

  Widget _productCard(_Product product, {bool comingSoon = false}) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: WorkspacePalette.surface(context, Colors.white),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFE7E9EF)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x08000000),
              blurRadius: 18,
              offset: Offset(0, 7),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: product.color.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(17),
                        child: Image.asset(
                          product.imageAsset,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Center(
                            child: Icon(
                              product.icon,
                              size: 70,
                              color: product.color,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 17,
                      top: 14,
                      child: _Tag(label: product.tag),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 17),
            Text(
              product.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _forest,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              product.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: WorkspacePalette.muted(context, Color(0xFF5E6472)),
                height: 1.5,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 12),
            if (!comingSoon)
              TextButton.icon(
                onPressed: () {
                  setState(() => _selectedProduct = product.name);
                  _scrollTo('Contact');
                },
                style: TextButton.styleFrom(
                  foregroundColor: _forest,
                  padding: EdgeInsets.zero,
                ),
                icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                label: const Text(
                  'Ask about this product',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                ),
              ),
          ],
        ),
      );

  Widget _comingSoonPanel() => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: _cream,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFF0DADA)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dry fruits',
                        style: TextStyle(
                          color: _forest,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'A carefully selected range is on its way.',
                        style: TextStyle(
                          color: WorkspacePalette.muted(
                              context, Color(0xFF5E6472)),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const _Tag(label: 'COMING SOON'),
              ],
            ),
            const SizedBox(height: 22),
            LayoutBuilder(
              builder: (context, constraints) {
                final count = constraints.maxWidth >= 1000
                    ? 3
                    : constraints.maxWidth >= 620
                        ? 2
                        : 1;
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _comingSoonProducts.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: count,
                    crossAxisSpacing: 18,
                    mainAxisSpacing: 18,
                    childAspectRatio: count == 1 ? 0.9 : 1.02,
                  ),
                  itemBuilder: (context, index) => _productCard(
                    _comingSoonProducts[index],
                    comingSoon: true,
                  ),
                );
              },
            ),
          ],
        ),
      );

  Widget _aboutSection(GlobalKey key) => Container(
        key: key,
        color: _cream,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 76),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 760;
                final story = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'OUR STORY',
                      style: TextStyle(
                        color: _earth,
                        letterSpacing: 2,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Rooted in Bhabsa.\nInspired by nature.',
                      style: TextStyle(
                        color: _forest,
                        fontSize: 36,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Bhabsa Enterprises brings together traditional products and the simple values of village life. Based in Bhabsa, Saharanpur, we are building a thoughtful collection of familiar natural essentials for homes today.',
                      style: TextStyle(
                        color:
                            WorkspacePalette.muted(context, Color(0xFF5E6472)),
                        height: 1.8,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _Tag(label: 'Village roots'),
                        _Tag(label: 'Traditional products'),
                        _Tag(label: 'Made with care'),
                      ],
                    ),
                  ],
                );
                final illustration = Container(
                  height: compact ? 230 : 340,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: _cream,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Image.asset(
                    'assets/images/about-us.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => const Center(
                      child: Icon(
                        Icons.agriculture_outlined,
                        color: _leaf,
                        size: 115,
                      ),
                    ),
                  ),
                );
                if (compact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      illustration,
                      const SizedBox(height: 32),
                      story,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: illustration),
                    const SizedBox(width: 54),
                    Expanded(child: story),
                  ],
                );
              },
            ),
          ),
        ),
      );

  Widget _contactSection(GlobalKey key) => Container(
        key: key,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 76),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              children: [
                const _SectionHeading(
                  eyebrow: 'GET IN TOUCH',
                  title: 'We would love to hear from you',
                  subtitle:
                      'Ask us about a product, availability or anything else. We’ll open WhatsApp with your message ready to send.',
                ),
                const SizedBox(height: 34),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxWidth < 760;
                    final details = _contactDetails();
                    final form = _contactForm();
                    if (compact) {
                      return Column(
                        children: [
                          details,
                          const SizedBox(height: 20),
                          form,
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 4, child: details),
                        const SizedBox(width: 22),
                        Expanded(flex: 6, child: form),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      );

  Widget _contactDetails() => Container(
        padding: const EdgeInsets.all(26),
        decoration: BoxDecoration(
          color: _forest,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Contact details',
              style: TextStyle(
                color: Colors.white,
                fontSize: 21,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 22),
            _contactLine(
              Icons.email_outlined,
              'Email',
              'bhabsaenterprises@gmail.com',
              () => _openLink(
                Uri(scheme: 'mailto', path: 'bhabsaenterprises@gmail.com'),
              ),
            ),
            const SizedBox(height: 19),
            _contactLine(
              Icons.phone_outlined,
              'Call us',
              '+91 98974 02339',
              () => _openLink(Uri(scheme: 'tel', path: _phoneNumbers[0])),
            ),
            const SizedBox(height: 19),
            _contactLine(
              Icons.phone_outlined,
              'Also available',
              '+91 97593 69274',
              () => _openLink(Uri(scheme: 'tel', path: _phoneNumbers[1])),
            ),
            const SizedBox(height: 19),
            _contactLine(
              Icons.location_on_outlined,
              'Address',
              'Village Bhabsa,\nSaharanpur, Uttar Pradesh',
              null,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () =>
                    _openLink(Uri.parse('https://wa.me/$_whatsAppNumber')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.chat_outlined, size: 18),
                label: const Text('Chat on WhatsApp'),
              ),
            ),
          ],
        ),
      );

  Widget _contactLine(
    IconData icon,
    String label,
    String value,
    VoidCallback? onTap,
  ) {
    final content = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: _leaf, size: 20),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xFFCAD2E1),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    if (onTap == null) return content;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: content,
      ),
    );
  }

  Widget _contactForm() => Container(
        padding: const EdgeInsets.all(26),
        decoration: BoxDecoration(
          color: WorkspacePalette.surface(context, Colors.white),
          border: Border.all(color: const Color(0xFFE7E9EF)),
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(
              color: Color(0x08000000),
              blurRadius: 18,
              offset: Offset(0, 7),
            ),
          ],
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Send an enquiry',
                style: TextStyle(
                  color: _forest,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 20),
              _formField(
                controller: _nameController,
                label: 'Your name',
                icon: Icons.person_outline,
                validator: (value) => (value?.trim().isEmpty ?? true)
                    ? 'Please enter your name.'
                    : null,
              ),
              const SizedBox(height: 14),
              _formField(
                controller: _phoneController,
                label: 'Phone number',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
                validator: (value) {
                  final digits = (value ?? '').trim();
                  return !RegExp(r'^[6-9][0-9]{9}$').hasMatch(digits)
                      ? 'Enter a valid 10-digit Indian mobile number.'
                      : null;
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                key: ValueKey(_selectedProduct ?? 'unselected-product'),
                initialValue: _selectedProduct,
                hint: const Text('Select a product'),
                validator: (value) =>
                    value == null ? 'Please select a product.' : null,
                decoration: _fieldDecoration(
                  label: 'Product',
                  icon: Icons.shopping_bag_outlined,
                ),
                items: [
                  'General enquiry',
                  ..._products.map((product) => product.name),
                  'Dry fruits (coming soon)',
                ]
                    .map(
                      (product) => DropdownMenuItem(
                        value: product,
                        child: Text(
                          product,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedProduct = value);
                  }
                },
              ),
              const SizedBox(height: 14),
              _formField(
                controller: _messageController,
                label: 'Message',
                icon: Icons.chat_bubble_outline,
                maxLines: 4,
                validator: (value) => (value?.trim().isEmpty ?? true)
                    ? 'Please enter your message.'
                    : null,
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _isSending ? null : _sendWhatsAppMessage,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.buttonColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  icon: _isSending
                      ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded, size: 18),
                  label: Text(
                    _isSending ? 'Opening WhatsApp...' : 'Send via WhatsApp',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Your message will be prepared in WhatsApp. You can review it before sending.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: WorkspacePalette.muted(context, Color(0xFF697080)),
                  height: 1.45,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      );

  InputDecoration _fieldDecoration({
    required String label,
    required IconData icon,
  }) =>
      InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 19, color: _leaf),
        filled: true,
        fillColor: WorkspacePalette.field(context, const Color(0xFFFFFAFA)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(
              color: WorkspacePalette.outline(context, Color(0xFFE7DDE0))),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(
              color: WorkspacePalette.outline(context, Color(0xFFE7DDE0))),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: _leaf, width: 1.4),
        ),
      );

  Widget _formField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    int maxLines = 1,
  }) =>
      TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        maxLines: maxLines,
        validator: validator,
        decoration: _fieldDecoration(label: label, icon: icon),
      );

  Widget _footer() => Container(
        color: _forest,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 25),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final row = Row(
                  children: [
                    const Expanded(
                      child: Text(
                        '© Bhabsa Enterprises · Village Bhabsa, Saharanpur (UP)',
                        style: TextStyle(
                          color: Color(0xFFCAD2E1),
                          fontSize: 12,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _scrollTo('Products'),
                      child: const Text(
                        'Products',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _scrollTo('Contact'),
                      child: const Text(
                        'Contact',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                );
                return constraints.maxWidth < 520
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '© Bhabsa Enterprises · Village Bhabsa, Saharanpur (UP)',
                            style: TextStyle(
                              color: Color(0xFFCAD2E1),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              TextButton(
                                onPressed: () => _scrollTo('Products'),
                                child: const Text(
                                  'Products',
                                  style: TextStyle(color: Colors.white),
                                ),
                              ),
                              TextButton(
                                onPressed: () => _scrollTo('Contact'),
                                child: const Text(
                                  'Contact',
                                  style: TextStyle(color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        ],
                      )
                    : row;
              },
            ),
          ),
        ),
      );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
  });

  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(
            eyebrow,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _NewHomeViewState._earth,
              letterSpacing: 2,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _NewHomeViewState._forest,
              fontSize: 30,
              height: 1.2,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: WorkspacePalette.muted(context, Color(0xFF5E6472)),
                fontSize: 14,
                height: 1.6,
              ),
            ),
          ),
        ],
      );
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .9),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: _NewHomeViewState._forest,
            fontSize: 9,
            letterSpacing: .7,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
}

class _Product {
  const _Product({
    required this.name,
    required this.description,
    required this.imageAsset,
    required this.icon,
    required this.color,
    required this.tag,
  });

  final String name;
  final String description;
  final String imageAsset;
  final IconData icon;
  final Color color;
  final String tag;
}

class _HeroSlide {
  const _HeroSlide({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.imageAsset,
    required this.icon,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final String imageAsset;
  final IconData icon;
}
