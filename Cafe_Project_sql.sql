  /*******************
   مشروع متكامل: تنظيف وتحليل بيانات مبيعات المقهى (Dirty Cafe Sales Project)
   الوصف: تحويل البيانات من الصيغة العشوائية (Dirty Data) إلى بيانات منظمة وجاهزة للتحليل
*******************/

--------------------------------------------------------------------------------
-- المرحلة الأولى: استكشاف البيانات ومعرفة حجم التكرار
--------------------------------------------------------------------------------

-- 1. استعراض أول 10 صفوف من الجدول لرؤية المشاكل العامة
SELECT * FROM dirty_cafe_sales LIMIT 10;

-- 2. معرفة العدد الإجمالي للصفوف قبل البدء بالتنظيف
SELECT COUNT(*) as total_rows_before FROM dirty_cafe_sales;

-- 3. التحقق من وجود معاملات مكررة بناءً على رقم المعاملة الفريد
SELECT transaction_id, COUNT(*)
FROM dirty_cafe_sales
GROUP BY transaction_id
HAVING COUNT(*) > 1;


--------------------------------------------------------------------------------
-- المرحلة الثانية: إزالة الصفوف المكررة (Deduplication)
--------------------------------------------------------------------------------

-- استخدام معرف النظام المخفي (ctid) للإبقاء على أول صف وحذف النسخ المطابقة له
DELETE FROM dirty_cafe_sales
WHERE ctid NOT IN (
    SELECT MIN(ctid)
    FROM dirty_cafe_sales
    GROUP BY transaction_id
);


--------------------------------------------------------------------------------
-- المرحلة الثالثة: تنظيف النصوص والرموز الغريبة وتوحيد الأخطاء
--------------------------------------------------------------------------------

-- 1. إزالة المسافات الزائدة من أطراف النصوص
UPDATE dirty_cafe_sales
SET 
    item = TRIM(item),
    payment_method = TRIM(payment_method),
    location = TRIM(location);

-- 2. إزالة الرموز الخاصة والغريبة باستخدام التعبيرات النمطية (مع الحفاظ على المسافات)
UPDATE dirty_cafe_sales
SET 
    payment_method = REGEXP_REPLACE(payment_method, '[^a-zA-Z0-9 ]', '', 'g'),
    item = REGEXP_REPLACE(item, '[^a-zA-Z0-9 ]', '', 'g'),
    location = REGEXP_REPLACE(location, '[^a-zA-Z0-9 ]', '', 'g');

-- 3. تحويل الكلمات النصية الدالة على الخطأ أو الفقدان إلى قيم فارغة حقيقية [null]
UPDATE dirty_cafe_sales
SET 
    item = NULLIF(NULLIF(item, 'ERROR'), 'UNKNOWN'),
    location = NULLIF(NULLIF(location, 'ERROR'), 'UNKNOWN'),
    payment_method = NULLIF(NULLIF(payment_method, 'ERROR'), 'UNKNOWN'),
    quantity = NULLIF(NULLIF(quantity, 'ERROR'), 'UNKNOWN'),
    price_per_unit = NULLIF(NULLIF(price_per_unit, 'ERROR'), 'UNKNOWN'),
    total_spent = NULLIF(NULLIF(total_spent, 'ERROR'), 'UNKNOWN'),
    transaction_date = NULLIF(NULLIF(transaction_date, 'ERROR'), 'UNKNOWN');

-- 4. توحيد حالة الأحرف لتصبح كلها صغيرة منعاً لتشتت البيانات في التقارير
UPDATE dirty_cafe_sales
SET 
    item = LOWER(item),
    payment_method = LOWER(payment_method),
    location = LOWER(location);


--------------------------------------------------------------------------------
-- المرحلة الرابعة: تصحيح أنواع البيانات للأعمدة (Data Types Alteration)
--------------------------------------------------------------------------------

-- تحويل الأعمدة من نصوص عادية إلى أنواعها الحقيقية (أرقام صحيحة، عشرية، وتواريخ)
ALTER TABLE dirty_cafe_sales 
    ALTER COLUMN quantity TYPE INTEGER USING quantity::integer,
    ALTER COLUMN price_per_unit TYPE NUMERIC USING price_per_unit::numeric,
    ALTER COLUMN total_spent TYPE NUMERIC USING total_spent::numeric,
    ALTER COLUMN transaction_date TYPE DATE USING transaction_date::date;


--------------------------------------------------------------------------------
-- المرحلة الخامسة: الملء التلقائي الذكي للحسابات المفقودة (Data Imputation)
--------------------------------------------------------------------------------

-- 1. حساب السعر المفرَد المفقود إذا توفر إجمالي الفاتورة والكمية
UPDATE dirty_cafe_sales
SET price_per_unit = total_spent / quantity
WHERE price_per_unit IS NULL AND quantity > 0 AND total_spent IS NOT NULL;
 -- 2. حساب الإجمالي المفقود إذا توفر السعر والكمية
UPDATE dirty_cafe_sales
SET total_spent = quantity * price_per_unit
WHERE total_spent IS NULL AND quantity IS NOT NULL AND price_per_unit IS NOT NULL;

-- تثبيت وتنظيف مساحة التخزين وتحديث الإحصائيات بعد التعديلات الكبيرة
COMMIT;
VACUUM ANALYZE dirty_cafe_sales;


--------------------------------------------------------------------------------
-- المرحلة السادسة: استعلامات التحليل المتقدمة واستخراج التقارير (Data Analysis)
--------------------------------------------------------------------------------

-- استعلام 1: المؤشرات المالية الأساسية (إجمالي الأرباح، المنتجات المباعة، متوسط الفاتورة)
SELECT 
    SUM(total_spent) as total_revenue,
    SUM(quantity) as total_items_sold,
    ROUND(AVG(total_spent), 2) as average_order_value
FROM dirty_cafe_sales;

-- استعلام 2: تحليل المنتجات (الأكثر مبيعاً والأعلى تحقيقاً للأرباح)
SELECT 
    item, 
    COUNT(*) as number_of_orders,
    SUM(quantity) as total_quantity_sold, 
    SUM(total_spent) as total_revenue
FROM dirty_cafe_sales
WHERE item IS NOT NULL
GROUP BY item
ORDER BY total_revenue DESC;

-- استعلام 3: تحليل أداء الفروع والمواقع (أي المواقع تحقق مبيعات أعلى؟)
SELECT 
    location, 
    COUNT(*) as total_transactions,
    SUM(total_spent) as total_sales
FROM dirty_cafe_sales
WHERE location IS NOT NULL
GROUP BY location
ORDER BY total_sales DESC;

-- استعلام 4: تحليل طرق الدفع وسلوك المستهلك المالي
SELECT 
    payment_method, 
    COUNT(*) as usage_count,
    SUM(total_spent) as total_sales,
    ROUND(AVG(total_spent), 2) as avg_spent_per_method
FROM dirty_cafe_sales
WHERE payment_method IS NOT NULL
GROUP BY payment_method
ORDER BY total_sales DESC;

-- استعلام 5: تحليل المبيعات حسب أيام الأسبوع لمعرفة أيام الذروة والازدحام
SELECT 
    TO_CHAR(transaction_date, 'Day') as day_of_week,
    COUNT(*) as total_orders,
    SUM(total_spent) as total_sales
FROM dirty_cafe_sales
WHERE transaction_date IS NOT NULL
GROUP BY TO_CHAR(transaction_date, 'Day'), EXTRACT(DOW FROM transaction_date)
ORDER BY EXTRACT(DOW FROM transaction_date);

-- استعلام 6: استعلام تقدمي (Window Function) لترتيب وتحديد أعلى 10 فواتير قيمة في المقهى
SELECT 
    transaction_id,
    item,
    quantity,
    total_spent,
    DENSE_RANK() OVER (ORDER BY total_spent DESC) as sales_rank
FROM dirty_cafe_sales
WHERE total_spent IS NOT NULL
LIMIT 10;