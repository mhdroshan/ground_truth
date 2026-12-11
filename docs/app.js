(() => {
  'use strict';

  const APK_SHA256 = '8cb53975769708445ca7a218282b43d88f0bf9be2574482de89c01d163ce5373';
  const ZONE_RADIUS_KM = 2.0;

  /* --------------------------------------------------------------------------
     Theme Toggle (persisted light/dark synchronized with meta color-scheme)
     -------------------------------------------------------------------------- */
  function initThemeToggle() {
    const toggleBtn = document.getElementById('theme-toggle');
    const themeLabel = document.getElementById('theme-label');
    const colorSchemeMeta = document.querySelector('meta[name="color-scheme"]');
    if (!toggleBtn) return;

    const getResolvedTheme = () => {
      const explicit = document.documentElement.dataset.theme;
      if (explicit === 'light' || explicit === 'dark') return explicit;
      return window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
    };

    const applyTheme = (theme, persist) => {
      document.documentElement.dataset.theme = theme;
      if (colorSchemeMeta) colorSchemeMeta.setAttribute('content', theme);
      toggleBtn.setAttribute('aria-pressed', String(theme === 'dark'));
      if (themeLabel) {
        themeLabel.textContent = theme === 'dark' ? 'Dark' : 'Light';
      }
      if (persist) {
        try {
          localStorage.setItem('gt-theme', theme);
        } catch (_) {}
      }
    };

    applyTheme(getResolvedTheme(), false);

    toggleBtn.addEventListener('click', () => {
      const next = getResolvedTheme() === 'dark' ? 'light' : 'dark';
      applyTheme(next, true);
    });

    window.matchMedia('(prefers-color-scheme: dark)').addEventListener('change', (event) => {
      try {
        if (!localStorage.getItem('gt-theme')) {
          applyTheme(event.matches ? 'dark' : 'light', false);
        }
      } catch (_) {}
    });
  }

  /* --------------------------------------------------------------------------
     Responsive Navbar (ResizeObserver overflow measurement + popover menu)
     -------------------------------------------------------------------------- */
  function initResponsiveNav() {
    const headerInner = document.querySelector('.header-inner');
    const nav = document.querySelector('.site-nav');
    const navToggle = document.getElementById('nav-toggle');
    const menu = document.getElementById('site-menu');
    const brand = document.querySelector('.brand');
    const actions = document.querySelector('.header-actions');
    if (!headerInner || !nav || !navToggle || !menu || !brand || !actions) return;

    const measure = () => {
      nav.classList.add('is-measuring', 'is-wide');
      const available = headerInner.clientWidth - brand.offsetWidth - actions.offsetWidth - 48;
      const fitsInline = menu.scrollWidth <= available && menu.scrollHeight <= 48;
      nav.classList.toggle('is-wide', fitsInline);
      void menu.offsetWidth;
      nav.classList.remove('is-measuring');

      if (fitsInline && menu.matches(':popover-open') && typeof menu.hidePopover === 'function') {
        menu.hidePopover();
      }
    };

    const observer = new ResizeObserver(measure);
    observer.observe(headerInner);
    measure();

    menu.addEventListener('toggle', (event) => {
      navToggle.setAttribute('aria-expanded', String(event.newState === 'open'));
    });

    menu.addEventListener('click', (event) => {
      const link = event.target.closest('a');
      if (link && menu.matches(':popover-open') && typeof menu.hidePopover === 'function') {
        menu.hidePopover();
      }
    });
  }

  /* --------------------------------------------------------------------------
     Hero Dual-Perspective Switch (Journalist View vs Reader View)
     -------------------------------------------------------------------------- */
  function initHeroPerspective() {
    const buttons = Array.from(document.querySelectorAll('.switch-pill[data-perspective]'));
    const handset = document.getElementById('hero-handset');
    const chip = document.getElementById('hero-presence-chip');
    const caption = document.getElementById('hero-stage-caption');
    const journalistView = document.getElementById('hero-view-journalist');
    const readerView = document.getElementById('hero-view-reader');
    if (!buttons.length || !handset || !journalistView || !readerView) return;

    const copyByMode = {
      journalist: {
        chip: 'Inside Zone · 0.2 km',
        caption: 'Geofence locked · Presence verified by GPS + hardware integrity'
      },
      reader: {
        chip: 'Remote Reader · Verified Only',
        caption: 'Reading from anywhere · Remote rumor posts blocked at source'
      }
    };

    const setPerspective = (mode) => {
      handset.dataset.mode = mode;
      buttons.forEach((btn) => {
        const active = btn.dataset.perspective === mode;
        btn.classList.toggle('is-active', active);
        btn.setAttribute('aria-pressed', String(active));
      });

      const showJournalist = mode === 'journalist';
      journalistView.hidden = !showJournalist;
      readerView.hidden = showJournalist;

      if (chip) chip.textContent = copyByMode[mode].chip;
      if (caption) caption.textContent = copyByMode[mode].caption;
    };

    buttons.forEach((btn) => {
      btn.addEventListener('click', () => {
        const mode = btn.dataset.perspective;
        if (mode === 'journalist' || mode === 'reader') {
          setPerspective(mode);
        }
      });
    });
  }

  /* --------------------------------------------------------------------------
     Sticky Pinned Scroll Story (3 verification stages)
     -------------------------------------------------------------------------- */
  function initStickyStory() {
    const canvas = document.getElementById('story-canvas');
    const badge = document.getElementById('story-step-badge');
    const readiness = document.getElementById('story-readiness-label');
    const chapters = Array.from(document.querySelectorAll('.story-chapter[data-story-step]'));
    const tabs = Array.from(document.querySelectorAll('.story-tab[data-story-jump]'));
    if (!canvas || !chapters.length) return;

    const metaByStep = {
      '1': { badge: 'Stage 1 of 3 · Perimeter Lock', readiness: 'Zone 1.5 km' },
      '2': { badge: 'Stage 2 of 3 · Integrity Gate', readiness: 'Readiness 100%' },
      '3': { badge: 'Stage 3 of 3 · Eyewitness Feed', readiness: '78% Verified' }
    };

    const setActiveStep = (step) => {
      if (!metaByStep[step]) return;
      canvas.dataset.step = step;
      if (badge) badge.textContent = metaByStep[step].badge;
      if (readiness) readiness.textContent = metaByStep[step].readiness;

      chapters.forEach((chapter) => {
        chapter.classList.toggle('is-active', chapter.dataset.storyStep === step);
      });

      tabs.forEach((tab) => {
        const active = tab.dataset.storyJump === step;
        tab.classList.toggle('is-active', active);
        tab.setAttribute('aria-selected', String(active));
      });
    };

    tabs.forEach((tab) => {
      tab.addEventListener('click', () => {
        const step = tab.dataset.storyJump;
        if (!step) return;
        setActiveStep(step);
        const chapter = chapters.find((item) => item.dataset.storyStep === step);
        if (chapter) {
          const reduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
          chapter.scrollIntoView({ behavior: reduced ? 'auto' : 'smooth', block: 'center' });
        }
      });
    });

    if ('IntersectionObserver' in window) {
      const observer = new IntersectionObserver(
        (entries) => {
          entries.forEach((entry) => {
            if (entry.isIntersecting) {
              const step = entry.target.dataset.storyStep;
              if (step) setActiveStep(step);
            }
          });
        },
        {
          rootMargin: '-28% 0px -42% 0px',
          threshold: 0.2
        }
      );

      chapters.forEach((chapter) => observer.observe(chapter));
    }
  }

  /* --------------------------------------------------------------------------
     Interactive Geofence & Dispatch Simulator
     -------------------------------------------------------------------------- */
  function initSimulator() {
    const slider = document.getElementById('distance-slider');
    const output = document.getElementById('sim-distance-output');
    const presets = Array.from(document.querySelectorAll('.preset-btn[data-distance]'));
    const pin = document.getElementById('sim-phone-pin');
    const line = document.getElementById('sim-distance-line');
    const pinRing = document.getElementById('sim-pin-ring');
    const pinDot = document.getElementById('sim-pin-dot');
    const gateZone = document.getElementById('gate-zone');
    const gateAccess = document.getElementById('gate-access');
    const modeBadge = document.getElementById('sim-mode-badge');
    const postInput = document.getElementById('sim-post-input');
    const publishBtn = document.getElementById('sim-publish-btn');
    const lockMsg = document.getElementById('sim-lock-message');
    const feedList = document.getElementById('sim-feed-list');
    const feedCount = document.getElementById('sim-feed-count');
    if (!slider || !output || !feedList) return;

    let reportCount = 2;

    const updateDistanceUI = (rawVal) => {
      const dist = Number.parseFloat(rawVal);
      const inside = dist <= ZONE_RADIUS_KM;
      const formatted = dist.toFixed(1) + ' km';

      output.textContent = formatted;
      slider.value = String(dist);

      // Update presets state
      presets.forEach((btn) => {
        const match = Math.abs(Number.parseFloat(btn.dataset.distance) - dist) < 0.05;
        btn.classList.toggle('is-active', match);
      });

      // Position pin along X from zone center (110, 110) inside 320x220 viewBox
      // 2.0 km radius = 78px -> pixels per km inside scaled up cleanly, clamped to 292px
      const pxOffset = inside
        ? Math.round((dist / ZONE_RADIUS_KM) * 72)
        : Math.round(78 + ((dist - ZONE_RADIUS_KM) / 13.0) * 102);
      const pinX = Math.min(294, Math.max(116, 110 + pxOffset));

      if (pin) pin.setAttribute('transform', 'translate(' + pinX + ', 110)');
      if (line) {
        line.setAttribute('x2', String(pinX));
        line.setAttribute('stroke', inside ? 'var(--verified)' : 'var(--danger)');
      }
      if (pinRing) pinRing.setAttribute('stroke', inside ? 'var(--verified)' : 'var(--danger)');
      if (pinDot) pinDot.setAttribute('fill', inside ? 'var(--verified)' : 'var(--danger)');

      if (gateZone) {
        gateZone.textContent = inside ? 'Inside (' + formatted + ')' : 'Outside (' + formatted + ')';
        gateZone.className = 'mono ' + (inside ? 'gate-ok' : 'gate-locked');
      }

      if (gateAccess) {
        gateAccess.textContent = inside ? 'Read + Publish' : 'Read-Only Feed';
        gateAccess.className = 'mono ' + (inside ? 'gate-ok' : 'gate-locked');
      }

      if (modeBadge) {
        modeBadge.textContent = inside ? 'Publishing Unlocked' : 'Publishing Locked';
        modeBadge.className = 'sim-badge ' + (inside ? 'sim-badge-ok' : 'sim-badge-locked');
      }

      if (postInput) postInput.disabled = !inside;
      if (publishBtn) publishBtn.disabled = !inside;

      if (lockMsg) {
        lockMsg.textContent = inside
          ? 'Verified inside 2.0 km perimeter — ready to publish.'
          : 'Outside 2.0 km zone — Move closer to unlock journalist reporting.';
      }
    };

    slider.addEventListener('input', () => updateDistanceUI(slider.value));

    presets.forEach((btn) => {
      btn.addEventListener('click', () => updateDistanceUI(btn.dataset.distance));
    });

    if (publishBtn && postInput) {
      publishBtn.addEventListener('click', () => {
        const text = postInput.value.trim();
        const dist = Number.parseFloat(slider.value);
        if (!text || dist > ZONE_RADIUS_KM) return;

        const article = document.createElement('article');
        article.className = 'sim-post';

        const top = document.createElement('div');
        top.className = 'sim-post-top';

        const author = document.createElement('span');
        author.className = 'author-tier';
        author.textContent = 'You · ' + dist.toFixed(1) + ' km on-site';

        const score = document.createElement('span');
        score.className = 'mono sim-post-score';
        score.dataset.score = '1';
        score.textContent = '1 Verified';

        top.append(author, score);

        const body = document.createElement('p');
        body.textContent = text;

        const actions = document.createElement('div');
        actions.className = 'sim-post-actions';

        const verifyBtn = document.createElement('button');
        verifyBtn.type = 'button';
        verifyBtn.className = 'vote-chip is-voted';
        verifyBtn.dataset.vote = 'verify';
        verifyBtn.setAttribute('aria-pressed', 'true');
        verifyBtn.textContent = 'Verified (+20 XP)';

        const disputeBtn = document.createElement('button');
        disputeBtn.type = 'button';
        disputeBtn.className = 'vote-chip';
        disputeBtn.dataset.vote = 'dispute';
        disputeBtn.setAttribute('aria-pressed', 'false');
        disputeBtn.textContent = 'Disputed';

        actions.append(verifyBtn, disputeBtn);
        article.append(top, body, actions);
        feedList.prepend(article);

        reportCount += 1;
        if (feedCount) feedCount.textContent = reportCount + ' verified reports';
        postInput.value = '';
        if (lockMsg) lockMsg.textContent = 'Published to live on-site reader feed.';
      });
    }

    feedList.addEventListener('click', (event) => {
      const voteBtn = event.target.closest('.vote-chip[data-vote]');
      if (!voteBtn) return;

      const post = voteBtn.closest('.sim-post');
      const scoreEl = post && post.querySelector('.sim-post-score');
      const buttons = post ? Array.from(post.querySelectorAll('.vote-chip[data-vote]')) : [];
      if (!scoreEl) return;

      const baseScore = Number.parseInt(scoreEl.dataset.score || '1', 10);
      const isVerify = voteBtn.dataset.vote === 'verify';
      const alreadyVoted = voteBtn.classList.contains('is-voted');

      buttons.forEach((btn) => {
        btn.classList.remove('is-voted');
        btn.setAttribute('aria-pressed', 'false');
      });

      if (!alreadyVoted) {
        voteBtn.classList.add('is-voted');
        voteBtn.setAttribute('aria-pressed', 'true');
        scoreEl.textContent = isVerify ? (baseScore + 1) + ' Verified' : Math.max(0, baseScore - 1) + ' Verified · Flagged';
      } else {
        scoreEl.textContent = baseScore + ' Verified';
      }
    });

    updateDistanceUI(slider.value);
  }

  /* --------------------------------------------------------------------------
     Accessible App Screen Tablist
     -------------------------------------------------------------------------- */
  function initAppTabs() {
    const tablist = document.querySelector('.app-tablist[role="tablist"]');
    const tabs = Array.from(document.querySelectorAll('.app-tab[role="tab"]'));
    const panels = Array.from(document.querySelectorAll('.app-panel[role="tabpanel"]'));
    if (!tablist || !tabs.length || !panels.length) return;

    const activateTab = (tab, moveFocus) => {
      const targetId = tab.getAttribute('aria-controls');
      tabs.forEach((item) => {
        const selected = item === tab;
        item.classList.toggle('is-active', selected);
        item.setAttribute('aria-selected', String(selected));
        item.setAttribute('tabindex', selected ? '0' : '-1');
      });

      panels.forEach((panel) => {
        const active = panel.id === targetId;
        panel.hidden = !active;
        panel.classList.toggle('is-active', active);
      });

      if (moveFocus) tab.focus();
    };

    tabs.forEach((tab) => {
      tab.addEventListener('click', () => activateTab(tab, false));
    });

    tablist.addEventListener('keydown', (event) => {
      const current = document.activeElement;
      const idx = tabs.indexOf(current);
      if (idx === -1) return;

      let nextIdx = -1;
      if (event.key === 'ArrowRight') nextIdx = (idx + 1) % tabs.length;
      else if (event.key === 'ArrowLeft') nextIdx = (idx - 1 + tabs.length) % tabs.length;
      else if (event.key === 'Home') nextIdx = 0;
      else if (event.key === 'End') nextIdx = tabs.length - 1;

      if (nextIdx !== -1) {
        event.preventDefault();
        activateTab(tabs[nextIdx], true);
      }
    });
  }

  /* --------------------------------------------------------------------------
     SHA-256 Copy + Modal Dialog Progressive Enhancement
     -------------------------------------------------------------------------- */
  function initDownloadAndModal() {
    const copyBtn = document.getElementById('copy-hash-btn');
    const modalCopyBtn = document.getElementById('modal-copy-hash');
    const copyStatus = document.getElementById('copy-status');
    const dialog = document.getElementById('verify-dialog');

    const copySha256 = async () => {
      try {
        if (navigator.clipboard && navigator.clipboard.writeText) {
          await navigator.clipboard.writeText(APK_SHA256);
        } else {
          const area = document.createElement('textarea');
          area.value = APK_SHA256;
          area.setAttribute('readonly', '');
          area.style.position = 'fixed';
          area.style.opacity = '0';
          document.body.appendChild(area);
          area.select();
          document.execCommand('copy');
          area.remove();
        }
        if (copyStatus) copyStatus.textContent = 'SHA-256 checksum copied to clipboard.';
        if (modalCopyBtn) modalCopyBtn.textContent = 'Copied SHA-256';
      } catch (_) {
        if (copyStatus) copyStatus.textContent = 'Copy manually inside Checksum & Permissions.';
      }
    };

    if (copyBtn) copyBtn.addEventListener('click', copySha256);
    if (modalCopyBtn) modalCopyBtn.addEventListener('click', copySha256);

    // Fallback for browsers without native Invoker Commands (`command` attribute)
    const supportsCommands = 'commandForElement' in HTMLButtonElement.prototype;
    if (!supportsCommands && dialog) {
      document.querySelectorAll('[data-open-dialog="verify-dialog"]').forEach((trigger) => {
        trigger.addEventListener('click', () => {
          if (!dialog.open) dialog.showModal();
        });
      });

      document.querySelectorAll('[data-close-dialog="verify-dialog"]').forEach((closer) => {
        closer.addEventListener('click', () => {
          if (dialog.open) dialog.close();
        });
      });

      dialog.addEventListener('click', (event) => {
        if (event.target === dialog) dialog.close();
      });
    }
  }

  /* --------------------------------------------------------------------------
     Scroll Progress Hairline Fallback (if CSS animation-timeline unsupported)
     -------------------------------------------------------------------------- */
  function initScrollProgressFallback() {
    const bar = document.querySelector('.scroll-progress');
    if (!bar) return;

    const prefersReduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    const supportsScrollTimeline =
      typeof CSS !== 'undefined' &&
      typeof CSS.supports === 'function' &&
      CSS.supports('animation-timeline: scroll(root block)');

    if (prefersReduced || supportsScrollTimeline) return;

    let ticking = false;
    const update = () => {
      const scrollable = document.documentElement.scrollHeight - window.innerHeight;
      const ratio = scrollable > 0 ? Math.min(1, Math.max(0, window.scrollY / scrollable)) : 0;
      bar.style.transform = 'scaleX(' + ratio.toFixed(4) + ')';
      ticking = false;
    };

    window.addEventListener('scroll', () => {
      if (!ticking) {
        ticking = true;
        window.requestAnimationFrame(update);
      }
    }, { passive: true });
    update();
  }

  document.addEventListener('DOMContentLoaded', () => {
    initThemeToggle();
    initResponsiveNav();
    initHeroPerspective();
    initStickyStory();
    initSimulator();
    initAppTabs();
    initDownloadAndModal();
    initScrollProgressFallback();
  });
})();
