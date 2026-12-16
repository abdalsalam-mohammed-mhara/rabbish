const MAX_INPUT_BYTES = 12 * 1024 * 1024;
const MAX_OUTPUT_CHARS = 1_100_000;
const MAX_IMAGE_DIMENSION = 1200;

export const prepareLocalImage = (file) => new Promise((resolve, reject) => {
  if (!file?.type?.startsWith('image/')) {
    reject(new Error('اختر ملف صورة صالحًا.'));
    return;
  }

  if (file.size > MAX_INPUT_BYTES) {
    reject(new Error('حجم الصورة يتجاوز 12 ميغابايت. اختر صورة أصغر.'));
    return;
  }

  const objectUrl = URL.createObjectURL(file);
  const image = new Image();

  image.onload = () => {
    const scale = Math.min(1, MAX_IMAGE_DIMENSION / Math.max(image.naturalWidth, image.naturalHeight));
    const canvas = document.createElement('canvas');
    canvas.width = Math.max(1, Math.round(image.naturalWidth * scale));
    canvas.height = Math.max(1, Math.round(image.naturalHeight * scale));
    const context = canvas.getContext('2d');

    if (!context) {
      URL.revokeObjectURL(objectUrl);
      reject(new Error('تعذر تجهيز الصورة في هذا المتصفح.'));
      return;
    }

    context.drawImage(image, 0, 0, canvas.width, canvas.height);
    const dataUrl = canvas.toDataURL('image/webp', 0.8);
    URL.revokeObjectURL(objectUrl);

    if (dataUrl.length > MAX_OUTPUT_CHARS) {
      reject(new Error('الصورة ما زالت كبيرة بعد الضغط. اختر صورة أصغر.'));
      return;
    }

    resolve(dataUrl);
  };

  image.onerror = () => {
    URL.revokeObjectURL(objectUrl);
    reject(new Error('تعذر قراءة الصورة المحددة.'));
  };

  image.src = objectUrl;
});
