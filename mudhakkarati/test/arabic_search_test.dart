import 'package:flutter_test/flutter_test.dart';
import 'package:mudhakkarati/core/text/arabic_search.dart';

void main() {
  test('يتجاهل «ال» التعريف ويحدّد الكلمة فقط', () {
    final r = smartSearchRanges('الكتاب المفيد', 'كتاب');
    expect(r.length, 1);
    expect(r.first.$1, 2); // بداية «كتاب» داخل «الكتاب»
    expect(r.first.$2, 6);
  });

  test('يطابق مع «ال» أو بدونها في الاتجاهين', () {
    expect(smartSearchRanges('كتاب', 'الكتاب').length, 1);
    expect(smartSearchRanges('الكتاب', 'كتاب').length, 1);
  });

  test('يوحّد الهمزات وأشكال الألف', () {
    expect(smartSearchRanges('إبراهيم أحمد', 'ابراهيم').length, 1);
    expect(smartSearchRanges('ابراهيم', 'أبراهيم').length, 1);
  });

  test('يوحّد التاء المربوطة والألف المقصورة', () {
    expect(smartSearchRanges('مدرسة', 'مدرسه').length, 1);
    expect(smartSearchRanges('مصطفى', 'مصطفي').length, 1);
  });

  test('يتجاهل التشكيل والتطويل', () {
    expect(smartSearchRanges('السَّلَامُ عليكم', 'سلام').length, 1);
    expect(smartSearchRanges('كــتــاب', 'كتاب').length, 1);
  });

  test('لا يجرّد «ال» وسط الكلمة (جمال/حال)', () {
    final r = smartSearchRanges('جمال', 'جمال');
    expect(r.length, 1);
    expect(r.first.$1, 0);
    expect(r.first.$2, 4);
  });

  test('يجد كلّ المواضع', () {
    expect(smartSearchRanges('بيت بيت بيت', 'بيت').length, 3);
  });

  test('لا نتيجة لما ليس موجودًا', () {
    expect(smartSearchRanges('مرحبا بالعالم', 'وداع'), isEmpty);
  });
}
