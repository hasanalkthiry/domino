export default {
  content: ['./index.html', './src/**/*.{ts,tsx}'],
  theme: {
    extend: {
      colors: {
        // لوحة ColorHunt الدافئة: خشب #533416، زيتوني #607938، كريمي #EEDFC7، كهرماني #CE7F20
        navy: { 950: '#17100a', 900: '#221810', 800: '#2e2115', 700: '#3d2d1c', 600: '#503b25' },
        gold: { 300: '#f0b968', 400: '#e09a35', 500: '#ce7f20', 600: '#a86415' },
        felt: { 800: '#3f5220', 700: '#4d6328', 600: '#607938' },
      },
      fontFamily: { sans: ['Tajawal', 'Segoe UI', 'Tahoma', 'sans-serif'] },
      boxShadow: { tile: '1px 2px 6px rgba(0,0,0,.45)', glow: '0 0 24px rgba(245,199,106,.35)' },
    },
  },
  plugins: [],
};
