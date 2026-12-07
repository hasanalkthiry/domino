export default {
  content: ['./index.html', './src/**/*.{ts,tsx}'],
  theme: {
    extend: {
      colors: {
        // هوية LUXURY CLASSIC المعتمدة في البريف
        navy: { 950: '#12110d', 900: '#171713', 800: '#211d17', 700: '#55432c', 600: '#6e5940' },
        gold: { 300: '#e9bd68', 400: '#d6a13d', 500: '#b98830', 600: '#8f6a24' },
        felt: { 600: '#1d5a41', 700: '#174b35', 800: '#103624' },
        ivory: { DEFAULT: '#f1e7d2', dark: '#d9cbb0' },
        slate: { 100: '#f5f0e7', 200: '#e6ddcb', 300: '#d3c8b4', 400: '#a99f8e', 500: '#8a8072' },
      },
      fontFamily: { sans: ['"IBM Plex Sans Arabic"', 'Tajawal', 'Segoe UI', 'Tahoma', 'sans-serif'] },
      boxShadow: {
        tile: '1px 2px 6px rgba(0,0,0,.45)',
        glow: '0 0 24px rgba(214,161,61,.35)',
        card: '0 10px 30px rgba(0,0,0,.35)',
      },
    },
  },
  plugins: [],
};
