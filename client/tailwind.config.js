export default {
  content: ['./index.html', './src/**/*.{ts,tsx}'],
  theme: {
    extend: {
      colors: {
        navy: { 950: '#0a1522', 900: '#0d1b2a', 800: '#12263a', 700: '#1b3a5c', 600: '#24507d' },
        gold: { 300: '#f7dc8f', 400: '#f5c76a', 500: '#e8ae3c', 600: '#c98f1f' },
        felt: { 800: '#1d4630', 700: '#23543a', 600: '#2c6a49' },
      },
      fontFamily: { sans: ['Tajawal', 'Segoe UI', 'Tahoma', 'sans-serif'] },
      boxShadow: { tile: '1px 2px 6px rgba(0,0,0,.45)', glow: '0 0 24px rgba(245,199,106,.35)' },
    },
  },
  plugins: [],
};
