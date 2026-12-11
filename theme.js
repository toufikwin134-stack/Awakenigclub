(function () {
  const storageKey = 'awakening-theme';
  const root = document.documentElement;
  const toggle = document.querySelector('[data-theme-toggle]');
  const systemPreference = window.matchMedia('(prefers-color-scheme: dark)');
  const labels = {
    en: { dark: 'Switch to dark mode', light: 'Switch to light mode' },
    fr: { dark: 'Passer au mode sombre', light: 'Passer au mode clair' },
    ar: { dark: 'التبديل إلى الوضع الداكن', light: 'التبديل إلى الوضع الفاتح' }
  };

  function getLabels() {
    return labels[root.lang.split('-')[0]] || labels.en;
  }

  function applyTheme(theme, save) {
    root.dataset.theme = theme;
    if (save) localStorage.setItem(storageKey, theme);
    if (!toggle) return;

    const targetTheme = theme === 'dark' ? 'light' : 'dark';
    const label = getLabels()[targetTheme];
    toggle.textContent = theme === 'dark' ? '☀️' : '🌙';
    toggle.setAttribute('aria-label', label);
    toggle.title = label;
    toggle.setAttribute('aria-pressed', String(theme === 'dark'));
  }

  const savedTheme = localStorage.getItem(storageKey);
  const initialTheme = savedTheme === 'dark' || savedTheme === 'light'
    ? savedTheme
    : systemPreference.matches ? 'dark' : 'light';
  applyTheme(initialTheme, false);

  if (toggle) {
    toggle.addEventListener('click', () => {
      applyTheme(root.dataset.theme === 'dark' ? 'light' : 'dark', true);
    });
  }

  systemPreference.addEventListener('change', event => {
    if (!localStorage.getItem(storageKey)) {
      applyTheme(event.matches ? 'dark' : 'light', false);
    }
  });

  window.addEventListener('awakening-language-change', () => {
    applyTheme(root.dataset.theme, false);
  });
})();
