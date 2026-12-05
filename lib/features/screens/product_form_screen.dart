import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/lang.dart';
import '../../core/models/category.dart';
import '../../core/models/product.dart';
import '../../core/providers/providers.dart';
import '../../core/repositories/category_repository.dart';
import '../../core/repositories/product_repository.dart';
import '../../core/services/logging_service.dart';
import '../../core/utils/formatters.dart';
import '../themes/app_theme.dart';
import '../widgets/category_icons.dart';
import '../widgets/common.dart';
import 'scanner_screen.dart';

/// Full add / edit product page (spec §2.8, §4.8, §9.3, Pro §2–3).
class ProductFormScreen extends ConsumerWidget {
  final Product? product;
  final String? initialBarcode;
  const ProductFormScreen({super.key, this.product, this.initialBarcode});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editing = product != null;
    return Scaffold(
      appBar: AppBar(title: Text(editing ? context.tr('ویرایش محصول', 'Edit product') : context.tr('افزودن محصول', 'Add product'))),
      body: AppBackground(
        child: SafeArea(
          top: false,
          child: ProductFormBody(
            product: product,
            initialBarcode: initialBarcode,
            quick: false,
            onSaved: (_) => Navigator.of(context).pop(),
          ),
        ),
      ),
    );
  }
}

/// Opens the «+ Quick add product» bottom sheet on the same page
/// (Pro §1–2, Quick Add Product). Returns the saved product.
Future<Product?> showQuickAddSheet(BuildContext context, {String? barcode}) {
  return showModalBottomSheet<Product>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.92, maxWidth: 720),
        child: ProductFormBody(
          quick: true,
          initialBarcode: barcode,
          onSaved: (p) => Navigator.of(ctx).pop(p),
          onCancel: () => Navigator.of(ctx).pop(),
        ),
      ),
    ),
  );
}

class ProductFormBody extends ConsumerStatefulWidget {
  final Product? product;
  final String? initialBarcode;
  final bool quick;
  final ValueChanged<Product> onSaved;
  final VoidCallback? onCancel;
  const ProductFormBody({
    super.key,
    this.product,
    this.initialBarcode,
    required this.quick,
    required this.onSaved,
    this.onCancel,
  });

  @override
  ConsumerState<ProductFormBody> createState() => _ProductFormBodyState();
}

class _ProductFormBodyState extends ConsumerState<ProductFormBody> {
  final _name = TextEditingController();
  final _price = TextEditingController();
  final _cost = TextEditingController();
  final _barcode = TextEditingController();
  final _code = TextEditingController();
  final _stock = TextEditingController();
  final _minStock = TextEditingController();
  final _supplier = TextEditingController();
  final _desc = TextEditingController();

  final _fName = FocusNode();
  final _fCost = FocusNode();
  final _fPrice = FocusNode();
  final _fBarcode = FocusNode();
  final _fCode = FocusNode();
  final _fStock = FocusNode();
  final _fMin = FocusNode();
  final _fSupplier = FocusNode();
  final _fDesc = FocusNode();

  int? _categoryId;
  bool _categoryTouched = false;
  String _unit = 'piece';
  String? _imagePath;
  bool _more = false;
  bool _saving = false;
  String? _barcodeDup;
  String? _codeDup;
  Category? _suggested;

  bool get _editing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    if (p != null) {
      _name.text = p.name;
      _price.text = Fmt.groupInt(p.price);
      _cost.text = p.purchasePrice == 0 ? '' : Fmt.groupInt(p.purchasePrice);
      _barcode.text = p.barcode ?? '';
      _code.text = p.productCode ?? '';
      _stock.text = p.stock == 0 ? '' : _qtyText(p.stock);
      _minStock.text = p.minStock == 0 ? '' : _qtyText(p.minStock);
      _supplier.text = p.supplier;
      _desc.text = p.description;
      _categoryId = p.categoryId;
      _categoryTouched = true;
      _unit = p.unit;
      _imagePath = p.imagePath;
      _more = true;
    } else {
      _barcode.text = widget.initialBarcode ?? '';
      _more = !widget.quick;
    }
    for (final c in [_name, _price, _cost]) {
      c.addListener(_refresh);
    }
    _name.addListener(_suggestCategory);
    _barcode.addListener(_checkDuplicates);
    _code.addListener(_checkDuplicates);
    if (_barcode.text.isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _checkDuplicates());
  }

  static String _qtyText(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  void _refresh() => setState(() {});

  void _suggestCategory() {
    if (_categoryTouched) return;
    final c = ref.read(servicesProvider).categories.suggestFor(_name.text);
    if (c?.id != _suggested?.id) setState(() => _suggested = c);
  }

  void _checkDuplicates() {
    final repo = ref.read(servicesProvider).products;
    final b = repo.duplicateBarcode(_barcode.text, excludeId: widget.product?.id);
    final c = repo.duplicateCode(_code.text, excludeId: widget.product?.id);
    final nb = b?.name;
    final nc = c?.name;
    if (nb != _barcodeDup || nc != _codeDup) {
      setState(() {
        _barcodeDup = nb;
        _codeDup = nc;
      });
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _price, _cost, _barcode, _code, _stock, _minStock, _supplier, _desc]) {
      c.dispose();
    }
    for (final f in [_fName, _fCost, _fPrice, _fBarcode, _fCode, _fStock, _fMin, _fSupplier, _fDesc]) {
      f.dispose();
    }
    super.dispose();
  }

  int? get _priceValue => Fmt.parsePrice(_price.text);
  int? get _costValue => _cost.text.trim().isEmpty ? (widget.quick ? null : 0) : Fmt.parsePrice(_cost.text);

  /// Save is enabled only when the required information is complete (§4.8).
  bool get _canSave {
    if (_saving) return false;
    if (_name.text.trim().isEmpty) return false;
    if (_priceValue == null) return false;
    if (widget.quick && !_editing && _costValue == null) return false;
    if (_cost.text.trim().isNotEmpty && Fmt.parsePrice(_cost.text) == null) return false;
    if (_barcodeDup != null || _codeDup != null) return false;
    return true;
  }

  Future<void> _scanBarcode() async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const ScannerScreen(mode: ScanMode.pick)),
    );
    if (code != null && mounted) {
      _barcode.text = code;
      _checkDuplicates();
    }
  }

  Future<void> _pickImage({required bool camera}) async {
    try {
      final path = await ref.read(servicesProvider).images.pick(camera: camera);
      if (path != null && mounted) setState(() => _imagePath = path);
    } catch (e) {
      if (mounted) {
        showToast(context, context.tr('انتخاب تصویر ممکن نشد. دسترسی را بررسی کنید.', 'Could not load the image. Check permissions.'),
            kind: ToastKind.error);
      }
    }
  }

  Future<void> _newCategory() async {
    final created = await showCategoryEditor(context, ref);
    if (created != null && mounted) {
      setState(() {
        _categoryId = created.id;
        _categoryTouched = true;
      });
    }
  }

  Future<void> _save() async {
    if (!_canSave) return;
    setState(() => _saving = true);
    final services = ref.read(servicesProvider);
    final now = DateTime.now();
    final base = widget.product;
    final p = Product(
      id: base?.id,
      name: _name.text.trim(),
      price: _priceValue!,
      purchasePrice: _costValue ?? 0,
      barcode: _barcode.text.trim().isEmpty ? null : _barcode.text.trim(),
      productCode: _code.text.trim().isEmpty ? null : _code.text.trim(),
      categoryId: _categoryId ?? (_categoryTouched ? null : _suggested?.id),
      description: _desc.text.trim(),
      imagePath: _imagePath,
      unit: _unit,
      stock: Fmt.parseQty(_stock.text) ?? 0,
      minStock: Fmt.parseQty(_minStock.text) ?? 0,
      supplier: _supplier.text.trim(),
      viewCount: base?.viewCount ?? 0,
      createdAt: base?.createdAt ?? now,
      updatedAt: now,
    );
    try {
      final settings = ref.read(settingsProvider);
      final saved = base == null
          ? services.products.insert(p)
          : services.products.update(p, recordPriceHistory: settings.priceHistoryEnabled);
      // Old image replaced → remove the file (§3.7).
      if (base?.imagePath != null && base!.imagePath != _imagePath) {
        await services.images.delete(base.imagePath);
      }
      ref.read(dataVersionProvider.notifier).bump();
      Haptics.success();
      if (!mounted) return;
      showToast(
        context,
        base == null
            ? (widget.quick
                ? context.tr('کالا با موفقیت ثبت شد.', 'Item registered successfully.')
                : context.tr('محصول با موفقیت ذخیره شد ✓', 'Product saved successfully ✓'))
            : context.tr('تغییرات ذخیره شد ✓', 'Changes saved ✓'),
      );
      widget.onSaved(saved);
    } on ProductValidationException catch (e) {
      Haptics.error();
      if (!mounted) return;
      final msg = switch (e.error) {
        ProductError.duplicateBarcode || ProductError.duplicateCode =>
          context.tr('این کالا قبلاً ثبت شده است.', 'This item has already been registered.'),
        ProductError.emptyName => context.tr('نام محصول الزامی است.', 'Product name is required.'),
        ProductError.invalidPrice => context.tr('قیمت معتبر وارد کنید.', 'Enter a valid price.'),
        ProductError.notFound => context.tr('محصول پیدا نشد.', 'Product not found.'),
      };
      showToast(context, msg, kind: ToastKind.error);
    } catch (e, st) {
      LoggingService.instance.error('product.save', e, st);
      if (mounted) {
        showToast(context, context.tr('مشکلی پیش آمد. لطفاً دوباره تلاش کنید.', 'A problem occurred. Please try again.'),
            kind: ToastKind.error);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _next(FocusNode? to) {
    if (to == null) {
      FocusScope.of(context).unfocus();
      if (_canSave) _save();
      return;
    }
    to.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final cats = ref.watch(categoriesProvider);
    final mz = context.mz;
    final fa = context.isFa;
    final quick = widget.quick;
    final currency = Fmt.currencyLabel;

    final fields = <Widget>[
      if (quick)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(children: [
            Icon(Icons.flash_on_rounded, color: mz.neon),
            const SizedBox(width: 8),
            Text(context.tr('افزودن سریع کالا', 'Quick add product'),
                style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          ]),
        ),
      _imagePicker(context),
      const SizedBox(height: 14),
      TextField(
        controller: _name,
        focusNode: _fName,
        autofocus: quick && !_editing,
        textInputAction: TextInputAction.next,
        onSubmitted: (_) => _next(quick ? _fCost : _fPrice),
        decoration: InputDecoration(
          labelText: '${context.tr('نام کالا', 'Item name')} *',
          prefixIcon: const Icon(Icons.inventory_2_outlined),
        ),
      ),
      if (_suggested != null && !_categoryTouched)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: ActionChip(
              avatar: Icon(Icons.auto_awesome_rounded, size: 18, color: mz.neon),
              label: Text('${context.tr('دسته‌بندی پیشنهادی', 'Suggested category')}: ${DefaultCategories.displayName(_suggested!.name, fa)}'),
              onPressed: () => setState(() {
                _categoryId = _suggested!.id;
                _categoryTouched = true;
              }),
            ),
          ),
        ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: _cost,
              focusNode: _fCost,
              keyboardType: TextInputType.number,
              inputFormatters: [ThousandsInputFormatter()],
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => _next(_fPrice),
              decoration: InputDecoration(
                labelText: '${context.tr('قیمت خرید', 'Purchase price')}${quick && !_editing ? ' *' : ''}',
                suffixText: currency,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _price,
              focusNode: _fPrice,
              keyboardType: TextInputType.number,
              inputFormatters: [ThousandsInputFormatter()],
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => _next(_fBarcode),
              decoration: InputDecoration(
                labelText: '${context.tr('قیمت فروش', 'Sale price')} *',
                suffixText: currency,
              ),
            ),
          ),
        ],
      ),
      if (_priceValue != null && _costValue != null && _costValue! > 0 && _priceValue! < _costValue!)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(context.tr('توجه: قیمت فروش کمتر از قیمت خرید است.', 'Note: sale price is lower than purchase price.'),
              style: TextStyle(color: mz.warning)),
        ),
      const SizedBox(height: 12),
      TextField(
        controller: _barcode,
        focusNode: _fBarcode,
        textInputAction: TextInputAction.next,
        onSubmitted: (_) => _next(_more ? _fCode : null),
        decoration: InputDecoration(
          labelText: context.tr('بارکد', 'Barcode'),
          prefixIcon: const Icon(Icons.qr_code_2_rounded),
          errorText: _barcodeDup != null
              ? '${context.tr('این کالا قبلاً ثبت شده است.', 'This item has already been registered.')} (${_barcodeDup!})'
              : null,
          suffixIcon: IconButton(
            tooltip: context.tr('اسکن بارکد', 'Scan barcode'),
            icon: Icon(Icons.qr_code_scanner_rounded, color: mz.neon),
            onPressed: _scanBarcode,
          ),
        ),
      ),
      const SizedBox(height: 12),
      _categoryPicker(context, cats, fa),
      const SizedBox(height: 4),
      if (quick && !_editing)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => setState(() => _more = !_more),
            icon: Icon(_more ? Icons.expand_less_rounded : Icons.expand_more_rounded),
            label: Text(_more ? context.tr('فیلدهای کمتر', 'Fewer fields') : context.tr('فیلدهای بیشتر', 'More fields')),
          ),
        ),
      AnimatedSize(
        duration: mz.fast,
        curve: Curves.easeOutCubic,
        child: !_more
            ? const SizedBox(width: double.infinity)
            : Column(
                children: [
                  const SizedBox(height: 8),
                  TextField(
                    controller: _code,
                    focusNode: _fCode,
                    textInputAction: TextInputAction.next,
                    onSubmitted: (_) => _next(_fStock),
                    decoration: InputDecoration(
                      labelText: context.tr('کد کالا / SKU', 'Product code / SKU'),
                      prefixIcon: const Icon(Icons.tag_rounded),
                      errorText: _codeDup != null
                          ? '${context.tr('این کالا قبلاً ثبت شده است.', 'This item has already been registered.')} (${_codeDup!})'
                          : null,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: ProductUnits.all.contains(_unit) ? _unit : 'piece',
                          decoration: InputDecoration(labelText: context.tr('واحد', 'Unit')),
                          items: [
                            for (final u in ProductUnits.all) DropdownMenuItem(value: u, child: Text(ProductUnits.label(u, fa))),
                          ],
                          onChanged: (v) => setState(() => _unit = v ?? 'piece'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _stock,
                          focusNode: _fStock,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹٠-٩.٫]'))],
                          textInputAction: TextInputAction.next,
                          onSubmitted: (_) => _next(_fMin),
                          decoration: InputDecoration(labelText: _editing ? context.tr('موجودی', 'Stock') : context.tr('موجودی اولیه', 'Initial stock')),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _minStock,
                          focusNode: _fMin,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹٠-٩.٫]'))],
                          textInputAction: TextInputAction.next,
                          onSubmitted: (_) => _next(_fSupplier),
                          decoration: InputDecoration(labelText: context.tr('حداقل موجودی', 'Minimum stock')),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _supplier,
                          focusNode: _fSupplier,
                          textInputAction: TextInputAction.next,
                          onSubmitted: (_) => _next(_fDesc),
                          decoration: InputDecoration(labelText: context.tr('تأمین‌کننده', 'Supplier')),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _desc,
                    focusNode: _fDesc,
                    minLines: 2,
                    maxLines: 5,
                    textInputAction: TextInputAction.newline,
                    decoration: InputDecoration(labelText: context.tr('توضیحات', 'Description'), alignLabelWithHint: true),
                  ),
                ],
              ),
      ),
      const SizedBox(height: 18),
    ];

    final buttons = Row(
      children: [
        if (widget.onCancel != null) ...[
          Expanded(
            child: OutlinedButton.icon(
              onPressed: widget.onCancel,
              icon: const Icon(Icons.close_rounded),
              label: Text(context.tr('انصراف', 'Cancel')),
            ),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          flex: 2,
          child: FilledButton.icon(
            onPressed: _canSave ? _save : null,
            icon: _saving
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.check_rounded),
            label: Text(_editing
                ? context.tr('ذخیره تغییرات', 'Save changes')
                : (quick ? context.tr('ثبت کالا', 'Register product') : context.tr('ذخیره محصول', 'Save product'))),
          ),
        ),
      ],
    );

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: Column(children: fields))),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: buttons),
        ),
      ],
    );
  }

  Widget _imagePicker(BuildContext context) {
    final mz = context.mz;
    final camera = ref.read(servicesProvider).images.cameraSupported;
    return Row(
      children: [
        GestureDetector(
          onTap: () => _pickImage(camera: false),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: mz.neon.withValues(alpha: 0.5)),
              boxShadow: mz.glowShadow(0.4),
            ),
            child: _imagePath == null
                ? SizedBox(
                    width: widget.quick ? 76 : 96,
                    height: widget.quick ? 76 : 96,
                    child: Icon(Icons.add_a_photo_rounded, color: mz.neon, size: 30),
                  )
                : ProductImage(path: _imagePath, size: widget.quick ? 76 : 96, radius: 17),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (camera)
                OutlinedButton.icon(
                  onPressed: () => _pickImage(camera: true),
                  icon: const Icon(Icons.photo_camera_rounded, size: 18),
                  label: Text(context.tr('دوربین', 'Camera')),
                ),
              OutlinedButton.icon(
                onPressed: () => _pickImage(camera: false),
                icon: const Icon(Icons.photo_library_rounded, size: 18),
                label: Text(context.tr('گالری', 'Gallery')),
              ),
              if (_imagePath != null)
                TextButton.icon(
                  onPressed: () => setState(() => _imagePath = null),
                  icon: Icon(Icons.delete_outline_rounded, size: 18, color: mz.error),
                  label: Text(context.tr('حذف تصویر', 'Remove'), style: TextStyle(color: mz.error)),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _categoryPicker(BuildContext context, List<Category> cats, bool fa) {
    final valid = cats.any((c) => c.id == _categoryId);
    return Row(
      children: [
        Expanded(
          child: DropdownButtonFormField<int>(
            value: valid ? _categoryId : null,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: context.tr('دسته‌بندی', 'Category'),
              prefixIcon: const Icon(Icons.category_rounded),
            ),
            items: [
              for (final c in cats)
                DropdownMenuItem(
                  value: c.id,
                  child: Row(children: [
                    Icon(CategoryIcons.of(c.icon), size: 18, color: Color(c.color)),
                    const SizedBox(width: 8),
                    Flexible(child: Text(DefaultCategories.displayName(c.name, fa), overflow: TextOverflow.ellipsis)),
                  ]),
                ),
            ],
            onChanged: (v) => setState(() {
              _categoryId = v;
              _categoryTouched = true;
            }),
          ),
        ),
        const SizedBox(width: 8),
        NeonIconButton(
          icon: Icons.add_rounded,
          tooltip: context.tr('دسته‌بندی جدید', 'New category'),
          onPressed: _newCategory,
        ),
      ],
    );
  }
}

/// Create / edit a category (spec §2.10, §17.4). Returns the saved category.
Future<Category?> showCategoryEditor(BuildContext context, WidgetRef ref, {Category? category}) async {
  final name = TextEditingController(text: category?.name ?? '');
  var icon = category?.icon ?? 24;
  var color = category?.color ?? CategoryIcons.colors.first;
  String? error;
  final result = await showDialog<Category>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        void save() {
          final repo = ref.read(servicesProvider).categories;
          try {
            final saved = category == null
                ? repo.create(name.text, icon: icon, color: color)
                : repo.update(category.copyWith(name: name.text, icon: icon, color: color));
            ref.read(dataVersionProvider.notifier).bump();
            Navigator.pop(ctx, saved);
          } on CategoryException catch (e) {
            setState(() => error = e.code == 'duplicate'
                ? ctx.tr('این دسته‌بندی وجود دارد.', 'This category already exists.')
                : ctx.tr('نام دسته‌بندی را وارد کنید.', 'Enter a category name.'));
          }
        }

        return AlertDialog(
          title: Text(category == null ? ctx.tr('دسته‌بندی جدید', 'New category') : ctx.tr('ویرایش دسته‌بندی', 'Edit category')),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: name,
                    autofocus: true,
                    decoration: InputDecoration(labelText: ctx.tr('نام', 'Name'), errorText: error),
                    onSubmitted: (_) => save(),
                  ),
                  const SizedBox(height: 14),
                  Text(ctx.tr('آیکون', 'Icon'), style: ctx.tt.labelLarge),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (var i = 0; i < CategoryIcons.all.length; i++)
                        InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => setState(() => icon = i),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              color: icon == i ? Color(color).withValues(alpha: 0.25) : null,
                              border: Border.all(color: icon == i ? Color(color) : Colors.transparent),
                            ),
                            child: Icon(CategoryIcons.all[i], size: 22, color: icon == i ? Color(color) : null),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(ctx.tr('رنگ', 'Color'), style: ctx.tt.labelLarge),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final c in CategoryIcons.colors)
                        GestureDetector(
                          onTap: () => setState(() => color = c),
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: Color(c),
                              shape: BoxShape.circle,
                              border: Border.all(color: color == c ? ctx.cs.onSurface : Colors.transparent, width: 2.5),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('انصراف', 'Cancel'))),
            FilledButton(onPressed: save, child: Text(ctx.tr('ذخیره', 'Save'))),
          ],
        );
      },
    ),
  );
  return result;
}
