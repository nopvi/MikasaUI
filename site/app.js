const messages = {
  id: {
    pageTitle: "MikasaUI — ruang desktop milikmu",
    metaDescription: "MikasaUI adalah setup desktop Hyprland bernuansa Kuura: shell Quickshell, kontrol cepat, settings, lock screen, dan integrasi musik.",
    brandAria: "MikasaUI, ke beranda",
    workspaceAria: "Pratinjau workspace",
    mainNavigation: "Navigasi utama",
    mobileNavigation: "Navigasi mobile",
    features: "Fitur",
    gallery: "Galeri",
    install: "Instalasi",
    networkAria: "Wi-Fi dan Bluetooth aktif",
    languageAria: "Pilih bahasa",
    openGitHub: "Buka GitHub MikasaUI",
    menuOpen: "Buka navigasi",
    menuClose: "Tutup navigasi",
    heroTitle: "Desktop yang terasa seperti <em>ruang milikmu.</em>",
    heroLead: "Satu bahasa visual yang menyatukan bar, quick settings, musik, notifikasi, sampai layar kunci. Lembut dilihat, enak dipakai setiap hari.",
    installStart: "Mulai instalasi",
    viewAppearance: "Lihat tampilannya",
    openSource: "Sumber terbuka",
    madeForHyprland: "Dibuat untuk Hyprland",
    desktopPreview: "MIKASAUI / PRATINJAU DESKTOP",
    livePreview: "PRATINJAU LANGSUNG",
    heroCaption: "MikasaUI — desktop dan sidebar",
    heroImageAria: "Perbesar screenshot desktop MikasaUI",
    heroImageAlt: "Desktop MikasaUI dengan bar atas, media pill, wallpaper Kuura, dan sidebar frosted glass",
    zoom: "Perbesar",
    desktopSidebarOpen: "Desktop · sidebar terbuka",
    designedAsOne: "Dibuat terasa menyatu",
    sameVisualLanguage: "Setiap panel satu bahasa visual",
    scrollToExplore: "GULIR UNTUK MENJELAJAH",
    introAria: "Ringkasan MikasaUI",
    notJustDotfiles: "BUKAN SEKADAR DOTFILES",
    introStatement: "Shell desktop yang dirakit dengan perhatian pada <strong>detail, ritme, dan rasa.</strong>",
    visualLanguage: "Bahasa visual",
    settingsPages: "Halaman Settings",
    kuuraWallpapers: "Wallpaper Kuura",
    builtForDailyFlow: "DIRANCANG UNTUK ALUR HARIAN",
    featuresTitle: "Yang kamu butuhkan,<br><em>selalu dekat.</em>",
    featuresIntro: "MikasaUI bukan desktop environment baru. Ini setup Hyprland yang dikurasi dengan shell Quickshell, helper kecil, dan aplikasi yang tampil serasi.",
    spotlightTitle: "Kontrol cepat tanpa kehilangan fokus.",
    spotlightBody: "Volume, brightness, media, capture, audio mode, dan notifikasi disusun dalam satu panel yang terasa ringan.",
    exploreSidebar: "Jelajahi sidebar",
    sidebarCaption: "Sidebar — kontrol cepat dan pusat notifikasi",
    sidebarImageAria: "Perbesar screenshot sidebar",
    sidebarImageAlt: "Panel sidebar MikasaUI menampilkan quick toggles, musik, slider volume, capture, dan notifikasi",
    musicTitle: "Musik yang ikut bernapas.",
    musicBody: "Artwork dan lirik tersinkron tampil di media pill. Mendukung Spotify, kew, dan player MPRIS lain.",
    preferencesTitle: "Preferensi tersimpan.",
    preferencesBody: "Kelola jaringan, Bluetooth, wallpaper, aksen, suara, daya, dan shell dari UI yang sama.",
    recordTitle: "Rekam, jeda, lanjut.",
    recordBody: "Screenshot area atau layar penuh. Recording punya audio modes dan pill kontrol mengambang.",
    workspaceTitle: "Ruang kerja yang tertata.",
    workspaceBody: "Hyprland Lua config, aturan jendela, workspace khusus, gesture, dan shortcut konsisten.",
    wallpaperTitle: "Suasana bisa berganti.",
    wallpaperBody: "Empat wallpaper Kuura 3840 × 2160 dan empat warna aksen siap dipilih di Settings.",
    auroraAlt: "Wallpaper Kuura aurora",
    moonlitAlt: "Wallpaper Kuura moonlit",
    snowfallAlt: "Wallpaper Kuura snowfall",
    galleryEyebrow: "LIHAT LEBIH DEKAT",
    galleryTitle: "Satu shell.<br><em>Banyak momen kecil.</em>",
    screenshotsCount: "SCREENSHOT · 06",
    galleryPrev: "Gulir galeri ke kiri",
    galleryNext: "Gulir galeri ke kanan",
    gallerySettingsCaption: "Settings — personalisasi wallpaper dan warna aksen",
    gallerySettingsAlt: "Halaman personalisasi di MikasaUI Settings",
    gallerySettingsText: "Personalisasi yang tersimpan",
    gallerySidebarCaption: "Sidebar — quick settings dan notifikasi",
    gallerySidebarAlt: "Sidebar MikasaUI",
    gallerySidebarText: "Kontrol di satu tempat",
    galleryQuickCaption: "Quick settings — kontrol volume dan audio output",
    galleryQuickAlt: "Popup quick settings untuk suara",
    galleryQuickText: "Popup yang dekat dengan bar",
    galleryLauncherCaption: "Fuzzel launcher — tema terminal yang serasi",
    galleryLauncherAlt: "Fuzzel launcher dengan tema MikasaUI",
    galleryLauncherText: "Cepat, tenang, familiar",
    galleryLockCaption: "Lock screen — wallpaper blur dan kartu login frosted glass",
    galleryLockAlt: "Lock screen MikasaUI",
    galleryLockText: "Transisi lembut sampai layar kunci",
    galleryMediaCaption: "Media pill — lirik yang bergerak bersama musik",
    galleryMediaAlt: "Media pill dengan lirik tersinkron",
    galleryMediaText: "Lirik ikut alur musik",
    galleryHint: "GESER UNTUK MELIHAT SEMUA",
    installEyebrow: "TIGA LANGKAH MENUJU DESKTOP BARU",
    installTitle: "Siap memberi ruang<br>untuk <em>ritme baru?</em>",
    installIntro: "MikasaUI berjalan di Linux dengan Hyprland dan Quickshell. Mulai dari Arch Linux atau CachyOS, lalu sesuaikan dengan setup kamu.",
    copyInstall: "Salin perintah instalasi",
    copy: "SALIN",
    copied: "TERSALIN",
    copyManual: "SALIN MANUAL",
    installCopied: "Perintah instalasi tersalin",
    cloneRepo: "Clone repository",
    runInstaller: "Jalankan installer",
    reloginHyprland: "Login ulang ke Hyprland",
    installStepOneTitle: "Pastikan fondasi siap.",
    installStepOneBody: "Hyprland dengan Lua config provider, Quickshell, Qt 6, kew, foot, dan fuzzel. Installer akan memeriksa dependency utama.",
    requirementsLink: "Lihat daftar dependency ↗",
    installStepTwoTitle: "Coba dengan aman.",
    installStepTwoBody: "Installer menyimpan backup sebelum menimpa konfigurasi. Gunakan dry run untuk melihat perubahan lebih dulu.",
    installStepThreeTitle: "Atur sesuai kebiasaan.",
    installStepThreeBody: "Pilih aplikasi, shortcut, wallpaper, dan aksen. Override user tetap dipertahankan saat installer berjalan.",
    docsLink: "Baca dokumentasi lengkap ↗",
    builtOn: "DIBANGUN DI ATAS",
    sourceLink: "Lihat source ↗",
    closingEyebrow: "BUKA SOURCE-NYA. BENTUK RUANGMU.",
    closingTitle: "Desktop-mu, <em>caramu.</em>",
    closingBody: "Fork, modifikasi, dan jadikan MikasaUI bagian dari ritme harianmu.",
    openRepository: "Buka repository",
    footerLine: "Dirakit dengan teliti untuk desktop Linux.",
    lightboxAria: "Screenshot MikasaUI",
    lightboxClose: "Tutup screenshot"
  },
  en: {
    pageTitle: "MikasaUI — a desktop space of your own",
    metaDescription: "MikasaUI is a Kuura-inspired Hyprland desktop setup with a Quickshell shell, quick controls, settings, a lock screen, and music integration.",
    brandAria: "MikasaUI, go to home",
    workspaceAria: "Workspace preview",
    mainNavigation: "Main navigation",
    mobileNavigation: "Mobile navigation",
    features: "Features",
    gallery: "Gallery",
    install: "Install",
    networkAria: "Wi-Fi and Bluetooth on",
    languageAria: "Choose language",
    openGitHub: "Open MikasaUI on GitHub",
    menuOpen: "Open navigation",
    menuClose: "Close navigation",
    heroTitle: "A desktop that feels like <em>your own space.</em>",
    heroLead: "One visual language ties together the bar, quick settings, music, notifications, and lock screen. Easy on the eyes, made for everyday use.",
    installStart: "Get started",
    viewAppearance: "Explore the look",
    openSource: "Open source",
    madeForHyprland: "Made for Hyprland",
    desktopPreview: "MIKASAUI / DESKTOP PREVIEW",
    livePreview: "LIVE PREVIEW",
    heroCaption: "MikasaUI — desktop and sidebar",
    heroImageAria: "Enlarge the MikasaUI desktop screenshot",
    heroImageAlt: "MikasaUI desktop with top bar, media pill, Kuura wallpaper, and frosted-glass sidebar",
    zoom: "Zoom in",
    desktopSidebarOpen: "Desktop · sidebar open",
    designedAsOne: "Designed to feel cohesive",
    sameVisualLanguage: "One visual language across every panel",
    scrollToExplore: "SCROLL TO EXPLORE",
    introAria: "MikasaUI overview",
    notJustDotfiles: "MORE THAN DOTFILES",
    introStatement: "A desktop shell built with care for <strong>detail, rhythm, and feel.</strong>",
    visualLanguage: "Visual language",
    settingsPages: "Settings pages",
    kuuraWallpapers: "Kuura wallpapers",
    builtForDailyFlow: "DESIGNED FOR YOUR DAILY FLOW",
    featuresTitle: "What you need,<br><em>always within reach.</em>",
    featuresIntro: "MikasaUI is not a new desktop environment. It is a curated Hyprland setup with a Quickshell shell, small helpers, and apps that fit right in.",
    spotlightTitle: "Quick controls, without losing focus.",
    spotlightBody: "Volume, brightness, media, capture, audio modes, and notifications come together in one lightweight panel.",
    exploreSidebar: "Explore the sidebar",
    sidebarCaption: "Sidebar — quick controls and notification center",
    sidebarImageAria: "Enlarge the sidebar screenshot",
    sidebarImageAlt: "MikasaUI sidebar with quick toggles, music, volume slider, capture, and notifications",
    musicTitle: "Music in motion.",
    musicBody: "Artwork and synced lyrics appear in the media pill. Supports Spotify, kew, and other MPRIS players.",
    preferencesTitle: "Your preferences, remembered.",
    preferencesBody: "Manage network, Bluetooth, wallpapers, accents, sound, power, and shell from one interface.",
    recordTitle: "Record, pause, resume.",
    recordBody: "Capture a selected area or the full screen. Recording includes audio modes and a floating control pill.",
    workspaceTitle: "A workspace that stays in order.",
    workspaceBody: "Hyprland Lua config, window rules, special workspaces, gestures, and consistent shortcuts.",
    wallpaperTitle: "Change the atmosphere.",
    wallpaperBody: "Choose from four 3840 × 2160 Kuura wallpapers and four accent colors in Settings.",
    auroraAlt: "Kuura aurora wallpaper",
    moonlitAlt: "Kuura moonlit wallpaper",
    snowfallAlt: "Kuura snowfall wallpaper",
    galleryEyebrow: "A CLOSER LOOK",
    galleryTitle: "One shell.<br><em>Many little moments.</em>",
    screenshotsCount: "SCREENSHOTS · 06",
    galleryPrev: "Scroll gallery left",
    galleryNext: "Scroll gallery right",
    gallerySettingsCaption: "Settings — wallpaper and accent color personalization",
    gallerySettingsAlt: "Personalization page in MikasaUI Settings",
    gallerySettingsText: "Personalization that sticks",
    gallerySidebarCaption: "Sidebar — quick settings and notifications",
    gallerySidebarAlt: "MikasaUI sidebar",
    gallerySidebarText: "Controls in one place",
    galleryQuickCaption: "Quick settings — volume and audio output controls",
    galleryQuickAlt: "Quick settings sound popup",
    galleryQuickText: "A popup close to the bar",
    galleryLauncherCaption: "Fuzzel launcher — a matching terminal theme",
    galleryLauncherAlt: "Fuzzel launcher with the MikasaUI theme",
    galleryLauncherText: "Fast, calm, familiar",
    galleryLockCaption: "Lock screen — blurred wallpaper and frosted login card",
    galleryLockAlt: "MikasaUI lock screen",
    galleryLockText: "A softer transition to your lock screen",
    galleryMediaCaption: "Media pill — lyrics moving along with the music",
    galleryMediaAlt: "Media pill with synced lyrics",
    galleryMediaText: "Lyrics that follow the music",
    galleryHint: "SWIPE TO SEE THEM ALL",
    installEyebrow: "THREE STEPS TO A NEW DESKTOP",
    installTitle: "Ready to make room<br>for a <em>new rhythm?</em>",
    installIntro: "MikasaUI runs on Linux with Hyprland and Quickshell. Start with Arch Linux or CachyOS, then tailor it to your setup.",
    copyInstall: "Copy installation command",
    copy: "COPY",
    copied: "COPIED",
    copyManual: "COPY MANUALLY",
    installCopied: "Installation command copied",
    cloneRepo: "Clone the repository",
    runInstaller: "Run the installer",
    reloginHyprland: "Log back into Hyprland",
    installStepOneTitle: "Make sure the foundations are in place.",
    installStepOneBody: "Hyprland with the Lua config provider, Quickshell, Qt 6, kew, foot, and fuzzel. The installer checks the main dependencies.",
    requirementsLink: "View the dependency list ↗",
    installStepTwoTitle: "Try it safely.",
    installStepTwoBody: "The installer backs up existing files before replacing configuration. Use a dry run to preview changes first.",
    installStepThreeTitle: "Make it your own.",
    installStepThreeBody: "Choose your apps, shortcuts, wallpaper, and accent. User overrides are preserved when the installer runs.",
    docsLink: "Read the full documentation ↗",
    builtOn: "BUILT ON",
    sourceLink: "View source ↗",
    closingEyebrow: "OPEN THE SOURCE. MAKE IT YOUR SPACE.",
    closingTitle: "Your desktop, <em>your way.</em>",
    closingBody: "Fork it, customize it, and make MikasaUI part of your daily rhythm.",
    openRepository: "Open repository",
    footerLine: "Thoughtfully crafted for the Linux desktop.",
    lightboxAria: "MikasaUI screenshot",
    lightboxClose: "Close screenshot"
  }
};

const languageToggle = document.querySelector("#languageToggle");
const menuButton = document.querySelector("#mobileMenuButton");
const mobileNav = document.querySelector("#mobileNav");
const clock = document.querySelector("#clock");
const year = document.querySelector("#year");
const copyButton = document.querySelector("#copyCommand");
const copyLabel = document.querySelector("#copyLabel");
const lightbox = document.querySelector("#lightbox");
const lightboxImage = document.querySelector("#lightboxImage");
const lightboxCaption = document.querySelector("#lightboxCaption");
let currentLanguage = "id";
let copyState = "idle";
let copyTimer;
let currentLightboxTrigger;

function message(key) {
  return messages[currentLanguage][key] ?? messages.id[key] ?? key;
}

function updateClock() {
  if (!clock) return;
  const locale = currentLanguage === "id" ? "id-ID" : "en-GB";
  clock.textContent = new Intl.DateTimeFormat(locale, { hour: "2-digit", minute: "2-digit", hour12: false }).format(new Date());
}

function updateCopyLabel() {
  if (!copyLabel) return;
  copyLabel.textContent = message(copyState === "copied" ? "copied" : copyState === "manual" ? "copyManual" : "copy");
  if (copyButton) {
    copyButton.setAttribute("aria-label", message(copyState === "copied" ? "installCopied" : "copyInstall"));
  }
}

function applyLanguage(language) {
  currentLanguage = language === "en" ? "en" : "id";
  const dictionary = messages[currentLanguage];
  document.documentElement.lang = currentLanguage;

  document.querySelectorAll("[data-i18n]").forEach((element) => {
    const value = dictionary[element.dataset.i18n];
    if (value !== undefined) element.textContent = value;
  });
  document.querySelectorAll("[data-i18n-html]").forEach((element) => {
    const value = dictionary[element.dataset.i18nHtml];
    if (value !== undefined) element.innerHTML = value;
  });
  document.querySelectorAll("[data-i18n-attr]").forEach((element) => {
    element.dataset.i18nAttr.split(";").forEach((entry) => {
      const separator = entry.indexOf(":");
      if (separator < 0) return;
      const attribute = entry.slice(0, separator).trim();
      const key = entry.slice(separator + 1).trim();
      if (dictionary[key] !== undefined) element.setAttribute(attribute, dictionary[key]);
    });
  });

  document.querySelectorAll("[data-language-option]").forEach((option) => {
    const active = option.dataset.languageOption === currentLanguage;
    option.classList.toggle("active", active);
    option.setAttribute("aria-current", active ? "true" : "false");
  });
  if (menuButton) {
    const expanded = menuButton.getAttribute("aria-expanded") === "true";
    menuButton.setAttribute("aria-label", message(expanded ? "menuClose" : "menuOpen"));
  }

  updateClock();
  updateCopyLabel();
  if (currentLightboxTrigger && lightbox?.open) {
    lightboxCaption.textContent = currentLightboxTrigger.dataset.caption || "MikasaUI";
    lightboxImage.alt = currentLightboxTrigger.querySelector("img")?.alt || currentLightboxTrigger.dataset.caption || "MikasaUI";
  }
}

let savedLanguage = "id";
try {
  const storedLanguage = window.localStorage.getItem("mikasaui-language");
  if (storedLanguage === "en" || storedLanguage === "id") savedLanguage = storedLanguage;
} catch {
  // Storage can be disabled; Indonesian remains the default.
}
applyLanguage(savedLanguage);
if (year) year.textContent = new Date().getFullYear();
window.setInterval(updateClock, 30_000);

languageToggle?.addEventListener("click", () => {
  const nextLanguage = currentLanguage === "id" ? "en" : "id";
  applyLanguage(nextLanguage);
  try {
    window.localStorage.setItem("mikasaui-language", nextLanguage);
  } catch {
    // The selection still applies for this page view when storage is unavailable.
  }
});

menuButton?.addEventListener("click", () => {
  const expanded = menuButton.getAttribute("aria-expanded") === "true";
  menuButton.setAttribute("aria-expanded", String(!expanded));
  menuButton.setAttribute("aria-label", message(expanded ? "menuOpen" : "menuClose"));
  if (mobileNav) mobileNav.hidden = expanded;
});
mobileNav?.querySelectorAll("a").forEach((link) => link.addEventListener("click", () => {
  mobileNav.hidden = true;
  menuButton?.setAttribute("aria-expanded", "false");
  menuButton?.setAttribute("aria-label", message("menuOpen"));
}));

const command = "git clone https://github.com/nopvi/MikasaUI.git\ncd MikasaUI\n./install.sh";
copyButton?.addEventListener("click", async () => {
  try {
    await navigator.clipboard.writeText(command);
    copyState = "copied";
    updateCopyLabel();
    window.clearTimeout(copyTimer);
    copyTimer = window.setTimeout(() => {
      copyState = "idle";
      updateCopyLabel();
    }, 1800);
  } catch {
    copyState = "manual";
    updateCopyLabel();
  }
});

const galleryTrack = document.querySelector("#galleryTrack");
document.querySelector("#galleryPrev")?.addEventListener("click", () => galleryTrack?.scrollBy({ left: -galleryTrack.clientWidth * .72, behavior: "smooth" }));
document.querySelector("#galleryNext")?.addEventListener("click", () => galleryTrack?.scrollBy({ left: galleryTrack.clientWidth * .72, behavior: "smooth" }));

const closeLightbox = () => lightbox?.close();
document.querySelectorAll("[data-lightbox]").forEach((trigger) => {
  trigger.addEventListener("click", () => {
    if (!lightbox || !lightboxImage || !lightboxCaption) return;
    currentLightboxTrigger = trigger;
    lightboxImage.src = trigger.dataset.lightbox;
    lightboxImage.alt = trigger.querySelector("img")?.alt || trigger.dataset.caption || "MikasaUI";
    lightboxCaption.textContent = trigger.dataset.caption || "MikasaUI";
    lightbox.showModal();
  });
});
document.querySelector("#lightboxClose")?.addEventListener("click", closeLightbox);
lightbox?.addEventListener("close", () => {
  currentLightboxTrigger = undefined;
});
lightbox?.addEventListener("click", (event) => {
  if (event.target === lightbox) closeLightbox();
});

// Progressive enhancement: cards remain visible without JS or observer support.
const motionCards = document.querySelectorAll(
  ".preview-window, .floating-pill, .intro-strip, .feature-spotlight, .feature-card, .gallery-card, .install-panel, .install-detail, .requirements, .closing-card"
);
const motionPreference = window.matchMedia("(prefers-reduced-motion: reduce)");
let cardObserver;

function revealCard(card) {
  card.classList.add("is-revealed");
  cardObserver?.unobserve(card);
}

function configureCardMotion() {
  cardObserver?.disconnect();
  document.documentElement.classList.remove("motion-enabled");
  if (motionPreference.matches || !("IntersectionObserver" in window)) return;

  try {
    cardObserver = new IntersectionObserver((entries) => {
      entries.forEach((entry) => {
        if (entry.isIntersecting) revealCard(entry.target);
      });
    }, { threshold: .08 });
    motionCards.forEach((card) => {
      card.classList.add("motion-card");
      if (!card.classList.contains("is-revealed")) cardObserver.observe(card);
    });
    document.documentElement.classList.add("motion-enabled");
  } catch {
    cardObserver?.disconnect();
    document.documentElement.classList.remove("motion-enabled");
  }
}

motionCards.forEach((card) => {
  card.addEventListener("transitionend", (event) => {
    if (event.target === card && event.propertyName === "opacity" && card.classList.contains("is-revealed")) {
      card.style.setProperty("--motion-delay", "0ms");
    }
  });
  card.addEventListener("focusin", () => revealCard(card));
});
motionPreference.addEventListener("change", configureCardMotion);
configureCardMotion();
