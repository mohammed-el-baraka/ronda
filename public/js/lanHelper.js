/**
 * Moroccan Ronda - LAN & Online QR Code Connection Helper (v4.0)
 * Works seamlessly on LAN, Cloud Servers, and inside the Android APK.
 */

class LANHelper {
  constructor() {
    this.networkInfo = null;
  }

  async fetchNetworkInfo(roomCode = '', baseUrl = '') {
    try {
      const origin = (baseUrl || '').replace(/\/+$/, '');
      const url = roomCode
        ? `${origin}/api/network-info?room=${encodeURIComponent(roomCode)}`
        : `${origin}/api/network-info`;
      const res = await fetch(url);
      if (res.ok) {
        this.networkInfo = await res.json();
        // If hosted on a public HTTPS cloud URL (e.g. Render/Railway), share the public URL!
        if (origin && origin.startsWith('https://')) {
          const shareUrl = roomCode ? `${origin}/?room=${roomCode}` : origin;
          this.networkInfo.primaryUrl = shareUrl;
          try {
            const qrRes = await fetch(`${origin}/api/qr?url=${encodeURIComponent(shareUrl)}`);
            if (qrRes.ok) {
              const qrJson = await qrRes.json();
              if (qrJson.qr) this.networkInfo.qrDataUrl = qrJson.qr;
            }
          } catch (_) {}
        }
        this.updateUI();
        return;
      }
      this.setOfflineFallback();
    } catch (e) {
      this.setOfflineFallback();
    }
  }

  setOfflineFallback() {
    const lobbyLanDisplay = document.getElementById('lobby-lan-ip');
    if (lobbyLanDisplay) {
      lobbyLanDisplay.textContent = 'اضبط السيرفر أو العب فردي';
    }
    const ipBadge = document.getElementById('lan-url-display');
    if (ipBadge) {
      ipBadge.textContent = window.location.href;
    }
  }

  updateUI() {
    if (!this.networkInfo) return;

    const qrImg = document.getElementById('lan-qr-image');
    if (qrImg && this.networkInfo.qrDataUrl) {
      qrImg.src = this.networkInfo.qrDataUrl;
    }

    const ipBadge = document.getElementById('lan-url-display');
    if (ipBadge && this.networkInfo.primaryUrl) {
      ipBadge.textContent = this.networkInfo.primaryUrl;
    }

    const lobbyLanDisplay = document.getElementById('lobby-lan-ip');
    if (lobbyLanDisplay && this.networkInfo.primaryUrl) {
      lobbyLanDisplay.textContent = this.networkInfo.primaryUrl;
    }
  }

  async copyJoinUrl() {
    const targetUrl = (this.networkInfo && this.networkInfo.primaryUrl) || window.location.href;
    try {
      await navigator.clipboard.writeText(targetUrl);
      this.showToast('تم نسخ الرابط! صيفطو لصحابك دابا');
    } catch (e) {
      prompt('انسخ هذا الرابط لمشاركته مع أصدقائك:', targetUrl);
    }
  }

  showToast(message) {
    const toast = document.getElementById('toast-notification');
    if (!toast) return;
    toast.textContent = message;
    toast.classList.add('show');
    setTimeout(() => {
      toast.classList.remove('show');
    }, 2800);
  }
}

window.lanHelper = new LANHelper();
