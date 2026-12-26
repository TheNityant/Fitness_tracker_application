'use strict';
window.repPhoto = {
  pick: (chat = false) => new Promise((resolve, reject) => {
    const input = document.createElement('input');
    input.type = 'file';
    input.accept = 'image/jpeg,image/png,image/webp';
    input.oncancel = () => resolve(null);
    input.onchange = async () => {
      const file = input.files?.[0];
      if (!file) return resolve(null);
      if (!['image/jpeg', 'image/png', 'image/webp'].includes(file.type) || file.size > 8 * 1024 * 1024) {
        return reject(new Error('Choose a JPEG, PNG or WebP photo under 8 MB.'));
      }
      const url = URL.createObjectURL(file);
      try {
        const image = new Image();
        image.src = url;
        await image.decode();
        // Crop and re-encode locally; never upload the source or its metadata.
        const canvas = document.createElement('canvas');
        canvas.width = canvas.height = 256;
        const ctx = canvas.getContext('2d');
        ctx.fillStyle = '#101811';
        ctx.fillRect(0, 0, 256, 256);
        const side = Math.min(image.naturalWidth, image.naturalHeight);
        if (chat) {
          const scale = 256 / Math.max(image.naturalWidth, image.naturalHeight);
          const width = image.naturalWidth * scale, height = image.naturalHeight * scale;
          ctx.drawImage(image, (256-width)/2, (256-height)/2, width, height);
        } else ctx.drawImage(image, (image.naturalWidth - side) / 2, (image.naturalHeight - side) / 2, side, side, 0, 0, 256, 256);
        const photo = canvas.toDataURL('image/jpeg', .78);
        if (photo.length > (chat ? 90000 : 120000)) throw new Error('This photo is too detailed. Choose a smaller image.');
        resolve(photo);
      } catch (error) { reject(error); }
      finally { URL.revokeObjectURL(url); }
    };
    input.click();
  }),
};
