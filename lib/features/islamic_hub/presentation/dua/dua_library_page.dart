import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/domain/dua.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/trackers/dua_tracker.dart';

class DuaLibraryPage extends StatefulWidget {
  const DuaLibraryPage({super.key});

  @override
  State<DuaLibraryPage> createState() => _DuaLibraryPageState();
}

class _DuaLibraryPageState extends State<DuaLibraryPage> {
  String _searchQuery = '';
  String _selectedCategory = 'All';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dua Library'),
        actions: [
          IconButton(
            tooltip: 'Add a personal dua',
            icon: const Icon(Icons.add),
            onPressed: () => _editCustomDua(context),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(120),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search duas...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest
                        .withValues(alpha: 0.3),
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                  onChanged: (value) =>
                      setState(() => _searchQuery = value.toLowerCase()),
                ),
                const SizedBox(height: 8),
                Consumer<DuaTracker>(
                  builder: (context, tracker, _) =>
                      _buildCategoryChips(context, tracker),
                ),
              ],
            ),
          ),
        ),
      ),
      body: Consumer<DuaTracker>(
        builder: (context, tracker, child) {
          if (!tracker.isInitialized) {
            return const Center(child: CircularProgressIndicator());
          }
          final filteredDuas = _getFilteredDuas(tracker);
          return Column(
            children: [
              if (tracker.loadError != null)
                _DuaLoadNotice(message: tracker.loadError!),
              Expanded(
                child: filteredDuas.isEmpty
                    ? SingleChildScrollView(
                        child: _buildEmptyState(context),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: filteredDuas.length,
                        itemBuilder: (context, index) {
                          final dua = filteredDuas[index];
                          return _DuaCard(
                            dua: dua,
                            isFavorite: tracker.isFavorite(dua.id),
                            isCustom: tracker.isCustomDua(dua.id),
                            onFavoriteToggle: () =>
                                _toggleFavorite(context, tracker, dua),
                            onEdit: tracker.isCustomDua(dua.id)
                                ? () => _editCustomDua(context, dua)
                                : null,
                            onDelete: tracker.isCustomDua(dua.id)
                                ? () => _deleteCustomDua(context, tracker, dua)
                                : null,
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCategoryChips(BuildContext context, DuaTracker tracker) {
    final categories = <String>{
      'All',
      'Favorites',
      'My duas',
      'Morning',
      'Evening',
      'Protection',
      'Forgiveness',
      'Guidance',
      'Provision',
      'Distress',
      'General',
      ..._allDuas.map((dua) => dua.category),
      ...tracker.customDuas.map((dua) => dua.category),
    }.toList();
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = _selectedCategory == category;
          return FilterChip(
            label: Text(category),
            selected: isSelected,
            onSelected: (_) => setState(() => _selectedCategory = category),
            backgroundColor: Theme.of(context)
                .colorScheme
                .surfaceContainerHighest
                .withValues(alpha: 0.3),
            selectedColor: Theme.of(context).colorScheme.primaryContainer,
            labelStyle: TextStyle(
              color: isSelected
                  ? Theme.of(context).colorScheme.onPrimaryContainer
                  : Theme.of(context).colorScheme.onSurface,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            ),
          );
        },
      ),
    );
  }

  List<Dua> _getFilteredDuas(DuaTracker tracker) {
    return [..._allDuas, ...tracker.customDuas].where((dua) {
      final matchesSearch = dua.title.toLowerCase().contains(_searchQuery) ||
          dua.arabicText.toLowerCase().contains(_searchQuery) ||
          dua.translation.toLowerCase().contains(_searchQuery) ||
          dua.transliteration.toLowerCase().contains(_searchQuery);
      final matchesCategory = _selectedCategory == 'All' ||
          (_selectedCategory == 'Favorites'
              ? tracker.isFavorite(dua.id)
              : _selectedCategory == 'My duas'
                  ? tracker.isCustomDua(dua.id)
                  : dua.category == _selectedCategory);
      return matchesSearch && matchesCategory;
    }).toList();
  }

  Future<void> _toggleFavorite(
    BuildContext context,
    DuaTracker tracker,
    Dua dua,
  ) async {
    try {
      await tracker.toggleFavorite(dua.id);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update favorite: $error')),
      );
    }
  }

  Future<void> _editCustomDua(BuildContext context, [Dua? existing]) async {
    final tracker = context.read<DuaTracker>();
    final formKey = GlobalKey<FormState>();
    var title = existing?.title ?? '';
    var arabicText = existing?.arabicText ?? '';
    var transliteration = existing?.transliteration ?? '';
    var translation = existing?.translation ?? '';
    var category = existing?.category ?? 'Personal';

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(existing == null ? 'Add a personal dua' : 'Edit dua'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: title,
                  maxLength: 100,
                  decoration: const InputDecoration(labelText: 'Title'),
                  onChanged: (value) => title = value,
                  validator: _requiredValidator,
                ),
                TextFormField(
                  initialValue: arabicText,
                  maxLength: 2000,
                  maxLines: 3,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                  decoration: const InputDecoration(
                    labelText: 'Arabic text',
                    alignLabelWithHint: true,
                  ),
                  onChanged: (value) => arabicText = value,
                  validator: _requiredValidator,
                ),
                TextFormField(
                  initialValue: transliteration,
                  maxLength: 500,
                  decoration:
                      const InputDecoration(labelText: 'Transliteration'),
                  onChanged: (value) => transliteration = value,
                  validator: _requiredValidator,
                ),
                TextFormField(
                  initialValue: translation,
                  maxLength: 1200,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Translation or meaning',
                    alignLabelWithHint: true,
                  ),
                  onChanged: (value) => translation = value,
                  validator: _requiredValidator,
                ),
                TextFormField(
                  initialValue: category,
                  maxLength: 40,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    hintText: 'Personal, travel, gratitude...',
                  ),
                  onChanged: (value) => category = value,
                  validator: _requiredValidator,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final dua = Dua(
                id: existing?.id ??
                    'personal_${DateTime.now().microsecondsSinceEpoch}',
                title: title.trim(),
                arabicText: arabicText.trim(),
                transliteration: transliteration.trim(),
                translation: translation.trim(),
                category: category.trim(),
              );
              try {
                if (existing == null) {
                  await tracker.addCustomDua(dua);
                } else {
                  await tracker.updateCustomDua(dua);
                }
                if (!dialogContext.mounted || !context.mounted) return;
                Navigator.pop(dialogContext);
              } catch (error) {
                if (!dialogContext.mounted || !context.mounted) return;
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(content: Text('Could not save dua: $error')),
                );
              }
            },
            child: Text(existing == null ? 'Save dua' : 'Save changes'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteCustomDua(
    BuildContext context,
    DuaTracker tracker,
    Dua dua,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete personal dua?'),
        content:
            Text('“${dua.title}” and its favorite marker will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await tracker.deleteCustomDua(dua.id);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete dua: $error')),
      );
    }
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off,
                size: 64,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.3)),
            const SizedBox(height: 16),
            Text('No duas found',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(
              'Try adjusting your search or category filter.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6)),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Predefined list of authentic Duas from Quran and Sunnah.
const List<Dua> _allDuas = [
  Dua(
    id: 'dua_1',
    title: 'Morning & Evening Protection',
    arabicText:
        'أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ',
    transliteration: 'A\'udhu bikalimatillahit-tammati min sharri ma khalaq',
    translation:
        'I seek refuge in the perfect words of Allah from the evil of what He has created.',
    category: 'Protection',
  ),
  Dua(
    id: 'dua_2',
    title: 'Morning Remembrance (Sayyid al-Istighfar)',
    arabicText:
        'اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ خَلَقْتَنِي وَأَنَا عَبْدُكَ...',
    transliteration:
        'Allahumma anta Rabbi la ilaha illa anta khalaqtani wa ana \'abduka...',
    translation:
        'O Allah, You are my Lord, there is no god but You. You created me and I am Your servant...',
    category: 'Morning',
  ),
  Dua(
    id: 'dua_3',
    title: 'Evening Remembrance',
    arabicText: 'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ...',
    transliteration: 'Amsayna wa amsal-mulku lillah...',
    translation:
        'We have reached the evening and the whole kingdom belongs to Allah...',
    category: 'Evening',
  ),
  Dua(
    id: 'dua_4',
    title: 'Before Sleeping',
    arabicText: 'بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا',
    transliteration: 'Bismika Allahumma amutu wa ahya',
    translation: 'In Your name, O Allah, I die and I live.',
    category: 'Evening',
  ),
  Dua(
    id: 'dua_5',
    title: 'Upon Waking',
    arabicText:
        'الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا وَإِلَيْهِ النُّشُورُ',
    transliteration:
        'Alhamdu lillahil-ladhi ahyana ba\'da ma amatana wa ilayhin-nushur',
    translation:
        'All praise is for Allah who gave us life after causing us to die, and to Him is the resurrection.',
    category: 'Morning',
  ),
  Dua(
    id: 'dua_6',
    title: 'For Forgiveness (Sayyid al-Istighfar)',
    arabicText:
        'اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ خَلَقْتَنِي وَأَنَا عَبْدُكَ وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ',
    transliteration:
        'Allahumma anta Rabbi la ilaha illa anta khalaqtani wa ana \'abduka...',
    translation:
        'O Allah, You are my Lord... I acknowledge Your favors upon me and I confess my sins. Forgive me, for none forgives sins except You.',
    category: 'Forgiveness',
  ),
  Dua(
    id: 'dua_7',
    title: 'For Guidance (Istikhara)',
    arabicText:
        'اللَّهُمَّ إِنِّي أَسْتَخِيرُكَ بِعِلْمِكَ وَأَسْتَقْدِرُكَ بِقُدْرَتِكَ وَأَسْأَلُكَ مِنْ فَضْلِكَ الْعَظِيمِ...',
    transliteration:
        'Allahumma inni astakhiruka bi\'ilmika wa astaqdiruka biqudratika wa as\'aluka min fadlika al-\'azim...',
    translation:
        'O Allah, I seek Your guidance through Your knowledge, and I seek Your power through Your might...',
    category: 'Guidance',
  ),
  Dua(
    id: 'dua_8',
    title: 'For Provision & Sustenance',
    arabicText:
        'اللَّهُمَّ إِنِّي أَسْأَلُكَ الْهُدَى وَالتُّقَى وَالْعَفَافَ وَالْغِنَى',
    transliteration:
        'Allahumma inni as\'aluka al-huda wa at-tuqa wal-\'afafa wal-ghina',
    translation:
        'O Allah, I ask You for guidance, piety, chastity, and self-sufficiency.',
    category: 'Provision',
  ),
  Dua(
    id: 'dua_9',
    title: 'In Times of Distress & Anxiety',
    arabicText:
        'اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْهَمِّ وَالْحُزْنِ وَالْعَجْزِ وَالْكَسَلِ وَالْبُخْلِ وَالْجُبْنِ وَضَلَعِ الدَّيْنِ وَغَلَبَةِ الرِّجَالِ',
    transliteration:
        'Allahumma inni a\'udhu bika minal-hammi wal-huzni wal-\'ajzi wal-kasali wal-bukhli wal-jubni wa dala\'id-dayni wa ghalabatir-rijal',
    translation:
        'O Allah, I seek refuge in You from anxiety, sorrow, weakness, laziness, miserliness, cowardice, the burden of debt, and being overpowered by men.',
    category: 'Distress',
  ),
  Dua(
    id: 'dua_10',
    title: 'For Parents',
    arabicText: 'رَبِّ ارْحَمْهُمَا كَمَا رَبَّيَانِي صَغِيرًا',
    transliteration: 'Rabbir-hamhuma kama rabbayani saghira',
    translation:
        'My Lord, have mercy upon them (my parents) as they brought me up when I was small.',
    category: 'General',
  ),
  Dua(
    id: 'dua_11',
    title: 'Entering the Mosque',
    arabicText: 'اللَّهُمَّ افْتَحْ لِي أَبْوَابَ رَحْمَتِكَ',
    transliteration: 'Allahumma iftah li abwaba rahmatik',
    translation: 'O Allah, open the doors of Your mercy for me.',
    category: 'General',
  ),
  Dua(
    id: 'dua_12',
    title: 'Leaving the Mosque',
    arabicText: 'اللَّهُمَّ إِنِّي أَسْأَلُكَ مِنْ فَضْلِكَ',
    transliteration: 'Allahumma inni as\'aluka min fadlik',
    translation: 'O Allah, I ask You from Your bounty.',
    category: 'General',
  ),
  Dua(
    id: 'dua_13',
    title: 'Before Eating',
    arabicText: 'بِسْمِ اللَّهِ وَعَلَى بَرَكَةِ اللَّهِ',
    transliteration: 'Bismillah wa \'ala barakatillah',
    translation: 'In the name of Allah and with the blessings of Allah.',
    category: 'General',
  ),
  Dua(
    id: 'dua_14',
    title: 'After Eating',
    arabicText:
        'الْحَمْدُ لِلَّهِ الَّذِي أَطْعَمَنِي هَذَا وَرَزَقَنِيهِ مِنْ غَيْرِ حَوْلٍ مِنِّي وَلَا قُوَّةٍ',
    transliteration:
        'Alhamdu lillahil-ladhi at\'amani hadha wa razaqanihi min ghayri hawlin minni wa la quwwah',
    translation:
        'All praise is for Allah who fed me this and provided it for me without any might or power from me.',
    category: 'General',
  ),
  Dua(
    id: 'dua_15',
    title: 'When Wearing New Clothes',
    arabicText:
        'الْحَمْدُ لِلَّهِ الَّذِي كَسَانِي هَذَا الثَّوْبَ وَرَزَقَنِيهِ مِنْ غَيْرِ حَوْلٍ مِنِّي وَلَا قُوَّةٍ',
    transliteration:
        'Alhamdu lillahil-ladhi kasani hadhath-thawba wa razaqanihi min ghayri hawlin minni wa la quwwah',
    translation:
        'All praise is for Allah who clothed me in this garment and provided it for me without any might or power from me.',
    category: 'General',
  ),
];

class _DuaCard extends StatelessWidget {
  const _DuaCard({
    required this.dua,
    required this.isFavorite,
    required this.isCustom,
    required this.onFavoriteToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final Dua dua;
  final bool isFavorite;
  final bool isCustom;
  final VoidCallback onFavoriteToggle;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  void _showDuaDetail(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dua.title),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Chip(label: Text(dua.category)),
                ),
                const SizedBox(height: 12),
                SelectableText(
                  dua.arabicText,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        height: 1.8,
                        fontFamily: 'Amiri',
                      ),
                ),
                const SizedBox(height: 16),
                Text(
                  dua.transliteration,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontStyle: FontStyle.italic,
                      ),
                ),
                const SizedBox(height: 12),
                SelectableText(
                  dua.translation,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 16),
                Text(
                  'For exact wording and source references, consult a trusted dua collection.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: dua.arabicText));
              if (!dialogContext.mounted || !context.mounted) return;
              Navigator.pop(dialogContext);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Arabic text copied.')),
              );
            },
            icon: const Icon(Icons.copy_outlined),
            label: const Text('Copy Arabic'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showDuaDetail(context),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      dua.category,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (isCustom)
                    PopupMenuButton<String>(
                      tooltip: 'Personal dua actions',
                      onSelected: (action) {
                        if (action == 'edit') onEdit?.call();
                        if (action == 'delete') onDelete?.call();
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(value: 'edit', child: Text('Edit')),
                        PopupMenuItem(value: 'delete', child: Text('Delete')),
                      ],
                    ),
                  IconButton(
                    icon: Icon(
                      isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: isFavorite
                          ? Colors.red
                          : theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                    onPressed: onFavoriteToggle,
                    tooltip: isFavorite
                        ? 'Remove from favorites'
                        : 'Add to favorites',
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                dua.title,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                dua.arabicText,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontFamily: 'Amiri',
                  height: 1.6,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.9),
                ),
                textDirection: TextDirection.rtl,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Text(
                dua.transliteration,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  fontStyle: FontStyle.italic,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                '💬 ${dua.translation}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DuaLoadNotice extends StatelessWidget {
  const _DuaLoadNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: ListTile(
        leading: const Icon(Icons.warning_amber_outlined),
        title: const Text('Dua collection notice'),
        subtitle: Text(message),
      ),
    );
  }
}

String? _requiredValidator(String? value) =>
    value == null || value.trim().isEmpty ? 'This field is required.' : null;
