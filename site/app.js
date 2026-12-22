const clock = document.querySelector("#clock");
const year = document.querySelector("#year");

function updateClock() {
  if (!clock) return;
  clock.textContent = new Intl.DateTimeFormat("id-ID", { hour: "2-digit", minute: "2-digit", hour12: false }).format(new Date());
}
updateClock();
window.setInterval(updateClock, 30_000);
if (year) year.textContent = new Date().getFullYear();

const menuButton = document.querySelector("#mobileMenuButton");
const mobileNav = document.querySelector("#mobileNav");
menuButton?.addEventListener("click", () => {
  const expanded = menuButton.getAttribute("aria-expanded") === "true";
  menuButton.setAttribute("aria-expanded", String(!expanded));
  menuButton.setAttribute("aria-label", expanded ? "Buka navigasi" : "Tutup navigasi");
  mobileNav.hidden = expanded;
});
mobileNav?.querySelectorAll("a").forEach((link) => link.addEventListener("click", () => {
  mobileNav.hidden = true;
  menuButton?.setAttribute("aria-expanded", "false");
  menuButton?.setAttribute("aria-label", "Buka navigasi");
}));

const command = "git clone https://github.com/nopvi/MikasaUI.git\ncd MikasaUI\n./install.sh";
const copyButton = document.querySelector("#copyCommand");
const copyLabel = document.querySelector("#copyLabel");
copyButton?.addEventListener("click", async () => {
  try {
    await navigator.clipboard.writeText(command);
    copyLabel.textContent = "TERSALIN";
    copyButton.setAttribute("aria-label", "Perintah instalasi tersalin");
    window.setTimeout(() => {
      copyLabel.textContent = "SALIN";
      copyButton.setAttribute("aria-label", "Salin perintah instalasi");
    }, 1800);
  } catch {
    copyLabel.textContent = "SALIN MANUAL";
  }
});

const galleryTrack = document.querySelector("#galleryTrack");
document.querySelector("#galleryPrev")?.addEventListener("click", () => galleryTrack?.scrollBy({ left: -galleryTrack.clientWidth * .72, behavior: "smooth" }));
document.querySelector("#galleryNext")?.addEventListener("click", () => galleryTrack?.scrollBy({ left: galleryTrack.clientWidth * .72, behavior: "smooth" }));

const lightbox = document.querySelector("#lightbox");
const lightboxImage = document.querySelector("#lightboxImage");
const lightboxCaption = document.querySelector("#lightboxCaption");
const closeLightbox = () => lightbox?.close();
document.querySelectorAll("[data-lightbox]").forEach((trigger) => {
  trigger.addEventListener("click", () => {
    if (!lightbox || !lightboxImage || !lightboxCaption) return;
    lightboxImage.src = trigger.dataset.lightbox;
    lightboxImage.alt = trigger.querySelector("img")?.alt || trigger.dataset.caption || "Screenshot MikasaUI";
    lightboxCaption.textContent = trigger.dataset.caption || "MikasaUI";
    lightbox.showModal();
  });
});
document.querySelector("#lightboxClose")?.addEventListener("click", closeLightbox);
lightbox?.addEventListener("click", (event) => {
  if (event.target === lightbox) closeLightbox();
});
