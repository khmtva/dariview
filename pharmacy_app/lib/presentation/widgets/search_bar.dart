import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/medicine_provider.dart';

class SearchDialog extends StatefulWidget {
  const SearchDialog({super.key});

  @override
  State<SearchDialog> createState() => _SearchDialogState();
}

class _SearchDialogState extends State<SearchDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MedicineProvider>();

    return AlertDialog(
      title: const Text('Поиск лекарств'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _controller,
            decoration: const InputDecoration(
              hintText: 'Введите название лекарства',
            ),
            onSubmitted: (_) => _onSearch(provider),
          ),
          const SizedBox(height: 16),
          if (provider.isLoading)
            const Center(child: CircularProgressIndicator()),
          if (!provider.isLoading && provider.searchResults.isEmpty)
            const Text('Ничего не найдено'),
          if (!provider.isLoading && provider.searchResults.isNotEmpty)
            SizedBox(
              height: 200,
              child: ListView.builder(
                itemCount: provider.searchResults.length,
                itemBuilder: (context, index) {
                  final medicine = provider.searchResults[index];
                  return ListTile(
                    title: Text(medicine.name ?? ''),
                    subtitle: Text(medicine.manufacturer ?? ''),
                    onTap: () {
                      Navigator.of(context).pop();
                    },
                  );
                },
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        ElevatedButton(
          onPressed: provider.isLoading ? null : () => _onSearch(provider),
          child: const Text('Найти'),
        ),
      ],
    );
  }

  void _onSearch(MedicineProvider provider) {
    final query = _controller.text.trim();
    if (query.length < 2) {
      return;
    }
    print('!!! SEARCH_DIALOG: Searching for query: "$query"');
    provider.searchMedicines(query);
  }
}
