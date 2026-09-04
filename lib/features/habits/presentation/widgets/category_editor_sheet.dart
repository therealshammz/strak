import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:activity_tracker/features/activities/domain/entities/category.dart';
import 'package:activity_tracker/core/providers.dart';
import 'package:activity_tracker/core/theme/app_colors.dart';

class CategoryEditorSheet extends ConsumerStatefulWidget {
  final Category? category;

  const CategoryEditorSheet({super.key, this.category});

  @override
  ConsumerState<CategoryEditorSheet> createState() => _CategoryEditorSheetState();
}

class _CategoryEditorSheetState extends ConsumerState<CategoryEditorSheet> {
  final _nameController = TextEditingController();
  int _colorIndex = 0;

  @override
  void initState() {
    super.initState();
    if (widget.category != null) {
      _nameController.text = widget.category!.name;
      _colorIndex = widget.category!.colorIndex;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = AppColors.getCategoryColor(_colorIndex);

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 24,
        right: 24,
        top: 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.category == null ? 'New Category' : 'Edit Category',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Category Name',
              border: OutlineInputBorder(),
            ),
            autofocus: true,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(10, (index) {
              final isSelected = _colorIndex == index;
              final color = AppColors.getCategoryColor(index);
              return GestureDetector(
                onTap: () => setState(() => _colorIndex = index),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: isSelected
                        ? Border.all(color: Theme.of(context).colorScheme.onSurface, width: 2)
                        : null,
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: FilledButton(
                  onPressed: _saveCategory,
                  style: FilledButton.styleFrom(
                    backgroundColor: color,
                  ),
                  child: Text(widget.category == null ? 'Create' : 'Save'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _saveCategory() async {
    if (_nameController.text.trim().isEmpty) return;

    final repo = ref.read(categoryRepositoryProvider);

    if (widget.category == null) {
      await repo.create(_nameController.text.trim(), colorIndex: _colorIndex);
    } else {
      final updated = widget.category!.copyWith(
        name: _nameController.text.trim(),
        colorIndex: _colorIndex,
      );
      await repo.update(updated);
    }

    ref.invalidate(categoryRepositoryProvider);

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.category == null
                ? 'Category created'
                : 'Category updated',
          ),
        ),
      );
    }
  }
}
