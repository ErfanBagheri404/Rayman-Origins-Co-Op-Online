/* ============================================================
   Rayman Origins Online Co-Op — interaction + scroll motion
   ============================================================ */
(() => {
  'use strict';

  const root = document.documentElement;
  const reduceMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  const gsap = window.gsap;
  const ScrollTrigger = window.ScrollTrigger;
  const hasGSAP = Boolean(gsap && ScrollTrigger);

  if (hasGSAP) gsap.registerPlugin(ScrollTrigger);

  /* ---------- Header state + reading progress ---------- */
  const header = document.querySelector('.site-header');
  const progressBar = document.getElementById('scroll-progress-bar');
  let scrollTicking = false;

  function updateScrollUI() {
    const y = window.scrollY || window.pageYOffset || 0;
    if (header) header.classList.toggle('is-scrolled', y > 24);
    if (progressBar) {
      const max = document.documentElement.scrollHeight - window.innerHeight;
      const progress = max > 0 ? Math.min(1, Math.max(0, y / max)) : 0;
      progressBar.style.width = `${(progress * 100).toFixed(2)}%`;
    }
    scrollTicking = false;
  }

  window.addEventListener('scroll', () => {
    if (!scrollTicking) {
      scrollTicking = true;
      requestAnimationFrame(updateScrollUI);
    }
  }, { passive: true });
  window.addEventListener('resize', updateScrollUI, { passive: true });
  updateScrollUI();

  /* ---------- Mobile navigation ---------- */
  const navToggle = document.querySelector('.nav-toggle');
  const siteNav = document.getElementById('site-nav');

  if (navToggle && siteNav) {
    const setMenu = (open) => {
      navToggle.setAttribute('aria-expanded', String(open));
      siteNav.classList.toggle('is-open', open);
    };

    navToggle.addEventListener('click', () => {
      setMenu(navToggle.getAttribute('aria-expanded') !== 'true');
    });

    siteNav.addEventListener('click', (event) => {
      if (event.target.closest('a')) setMenu(false);
    });

    document.addEventListener('keydown', (event) => {
      if (event.key === 'Escape' && navToggle.getAttribute('aria-expanded') === 'true') {
        setMenu(false);
        navToggle.focus();
      }
    });

    document.addEventListener('click', (event) => {
      if (siteNav.classList.contains('is-open') && !siteNav.contains(event.target) && !navToggle.contains(event.target)) {
        setMenu(false);
      }
    });

    window.addEventListener('resize', () => {
      if (window.innerWidth > 1020 && siteNav.classList.contains('is-open')) setMenu(false);
    }, { passive: true });
  }

  /* ---------- Install tabs ---------- */
  const tabs = Array.from(document.querySelectorAll('[role="tab"]'));

  function selectTab(tab) {
    tabs.forEach((item) => {
      const selected = item === tab;
      item.setAttribute('aria-selected', String(selected));
      item.tabIndex = selected ? 0 : -1;
      const panel = document.getElementById(item.getAttribute('aria-controls'));
      if (panel) panel.hidden = !selected;
    });
  }

  tabs.forEach((tab, index) => {
    tab.addEventListener('click', () => selectTab(tab));
    tab.addEventListener('keydown', (event) => {
      const arrows = ['ArrowRight', 'ArrowLeft', 'Home', 'End'];
      if (!arrows.includes(event.key)) return;
      event.preventDefault();
      let nextIndex;
      if (event.key === 'Home') nextIndex = 0;
      else if (event.key === 'End') nextIndex = tabs.length - 1;
      else nextIndex = (index + (event.key === 'ArrowRight' ? 1 : -1) + tabs.length) % tabs.length;
      const next = tabs[nextIndex];
      selectTab(next);
      next.focus();
    });
  });

  /* ---------- Copy code blocks ---------- */
  function fallbackCopy(text) {
    const area = document.createElement('textarea');
    area.value = text;
    area.setAttribute('readonly', '');
    area.style.position = 'fixed';
    area.style.top = '-1000px';
    area.style.opacity = '0';
    document.body.appendChild(area);
    area.select();
    const ok = document.execCommand('copy');
    document.body.removeChild(area);
    if (!ok) throw new Error('Copy command failed');
  }

  async function copyText(text) {
    if (navigator.clipboard && window.isSecureContext) {
      try {
        await navigator.clipboard.writeText(text);
        return;
      } catch (error) {
        /* fall through to the selection-based copy */
      }
    }
    fallbackCopy(text);
  }

  document.querySelectorAll('[data-copy]').forEach((button) => {
    button.addEventListener('click', async () => {
      const block = button.closest('.code-block');
      const code = block ? block.querySelector('code') : null;
      if (!code) return;
      const original = button.textContent;
      try {
        await copyText(code.textContent.replace(/\s+$/, ''));
        button.textContent = 'Copied';
        button.classList.add('is-copied');
      } catch (error) {
        const selection = window.getSelection();
        if (selection) {
          const range = document.createRange();
          range.selectNodeContents(code);
          selection.removeAllRanges();
          selection.addRange(range);
        }
        button.textContent = 'Press Ctrl+C';
      }
      window.setTimeout(() => {
        button.textContent = original;
        button.classList.remove('is-copied');
      }, 1600);
    });
  });

  /* ---------- Public IP helper ---------- */
  const ipButton = document.getElementById('ip-lookup');
  const ipOutput = document.getElementById('ip-output');

  if (ipButton && ipOutput) {
    let busy = false;
    ipButton.addEventListener('click', async () => {
      if (busy) return;
      busy = true;

      const label = ipButton.querySelector('span') || ipButton;
      const idleLabel = label.textContent;
      label.textContent = 'Looking up…';
      ipButton.disabled = true;
      ipButton.setAttribute('aria-busy', 'true');

      try {
        const response = await fetch('https://api.ipify.org?format=json', { cache: 'no-store' });
        if (!response.ok) throw new Error(`HTTP ${response.status}`);
        const data = await response.json();
        if (!data || !data.ip) throw new Error('No address returned');

        ipOutput.textContent = data.ip;
        ipOutput.dataset.state = 'ok';

        try {
          await copyText(data.ip);
          label.textContent = 'Copied to clipboard';
        } catch (copyError) {
          label.textContent = 'Copy the IP above';
        }
      } catch (error) {
        ipOutput.textContent = 'Lookup failed — check your connection and try again.';
        ipOutput.dataset.state = 'error';
        label.textContent = 'Try again';
      } finally {
        ipButton.disabled = false;
        ipButton.removeAttribute('aria-busy');
        busy = false;
        window.setTimeout(() => {
          label.textContent = idleLabel;
        }, 5000);
      }
    });
  }

  /* ---------- CSS reveal fallback ---------- */
  const revealElements = Array.from(document.querySelectorAll('[data-reveal]'));

  if (revealElements.length && 'IntersectionObserver' in window && !reduceMotion) {
    root.classList.add('reveal-ready');
    const observer = new IntersectionObserver((entries) => {
      entries.forEach((entry) => {
        if (entry.isIntersecting) {
          entry.target.classList.add('is-in');
          observer.unobserve(entry.target);
        }
      });
    }, { rootMargin: '0px 0px -8% 0px', threshold: 0.08 });
    revealElements.forEach((element) => observer.observe(element));
  }

  /* ---------- Pointer tilt on the hero media ---------- */
  function initTilt() {
    const visual = document.querySelector('[data-tilt]');
    if (!visual || reduceMotion) return;
    if (!window.matchMedia('(hover: hover) and (pointer: fine)').matches) return;

    let raf = 0;
    let targetX = 0;
    let targetY = 0;
    let currentX = 0;
    let currentY = 0;

    const tick = () => {
      currentX += (targetX - currentX) * 0.12;
      currentY += (targetY - currentY) * 0.12;
      visual.style.setProperty('--mx', currentX.toFixed(3));
      visual.style.setProperty('--my', currentY.toFixed(3));
      visual.style.setProperty('--rx', currentX.toFixed(3));
      visual.style.setProperty('--ry', currentY.toFixed(3));
      if (Math.abs(targetX - currentX) > 0.001 || Math.abs(targetY - currentY) > 0.001) {
        raf = requestAnimationFrame(tick);
      } else {
        raf = 0;
      }
    };

    const requestTick = () => {
      if (!raf) raf = requestAnimationFrame(tick);
    };

    visual.addEventListener('pointermove', (event) => {
      const rect = visual.getBoundingClientRect();
      if (!rect.width || !rect.height) return;
      targetX = ((event.clientX - rect.left) / rect.width) * 2 - 1;
      targetY = ((event.clientY - rect.top) / rect.height) * 2 - 1;
      requestTick();
    });

    visual.addEventListener('pointerleave', () => {
      targetX = 0;
      targetY = 0;
      requestTick();
    });
  }

  /* ---------- GSAP scroll motion ---------- */
  function initScrollMotion() {
    if (!hasGSAP || reduceMotion) return;

    ScrollTrigger.config({ ignoreMobileResize: true });

    /* Hero entrance: nav → eyebrow → headline → sub → CTAs → facts → media */
    const heroTimeline = gsap.timeline({
      defaults: { ease: 'power3.out', duration: 0.9 },
      delay: 0.06
    });

    heroTimeline
      .from('.site-header', { y: -18, autoAlpha: 0, duration: 0.6 }, 0)
      .from('.hero-eyebrow', { y: 18, autoAlpha: 0, duration: 0.6 }, 0.05)
      .from('.hero-brandline', { y: 22, autoAlpha: 0 }, 0.12)
      .from('.hero-word', { y: 54, autoAlpha: 0, stagger: 0.08 }, 0.18)
      .from('.lede', { y: 22, autoAlpha: 0 }, 0.34)
      .from('.hero-actions', { y: 20, autoAlpha: 0 }, 0.44)
      .from('.hero-facts', { y: 18, autoAlpha: 0 }, 0.52)
      .from('.hero-note', { y: 12, autoAlpha: 0, duration: 0.6 }, 0.6)
      .from('.hero-visual', { y: 36, autoAlpha: 0, scale: 0.96, duration: 1.1 }, 0.2)
      .from('.hero-bottom', { autoAlpha: 0, duration: 0.6 }, 0.9);

    /* Hero background drift */
    gsap.to('.hero-bg', {
      yPercent: 10,
      ease: 'none',
      scrollTrigger: {
        trigger: '.hero',
        start: 'top top',
        end: 'bottom top',
        scrub: true
      }
    });

    /* The dive: pinned, scrubbed zoom into the menu screen */
    const dive = document.querySelector('.dive');
    const screen = document.querySelector('[data-dive-screen]');
    const diveCopy = document.querySelector('[data-dive-copy]');
    const chrome = document.querySelector('[data-dive-chrome]');
    const caption = document.querySelector('[data-dive-caption]');
    const ghost = document.querySelector('[data-dive-ghost]');
    const hint = document.querySelector('[data-dive-hint]');

    if (dive && screen && diveCopy && hint) {
      const media = gsap.matchMedia();
      media.add('(min-width: 960px) and (min-height: 700px) and (hover: hover) and (pointer: fine)', () => {
        dive.classList.add('dive-enhanced');

        const finalScale = () => {
          const width = screen.offsetWidth || 1;
          const height = screen.offsetHeight || 1;
          return Math.max(window.innerWidth / width, window.innerHeight / height) * 1.02;
        };

        const finalY = () => {
          const sticky = dive.querySelector('.dive-sticky');
          if (!sticky) return 0;
          let top = 0;
          let node = screen;
          while (node && node !== sticky) {
            top += node.offsetTop;
            node = node.offsetParent;
          }
          return window.innerHeight / 2 - (top + screen.offsetHeight / 2);
        };

        const diveTimeline = gsap.timeline({
          defaults: { ease: 'none' },
          scrollTrigger: {
            trigger: dive,
            start: 'top top',
            end: () => `+=${Math.round(window.innerHeight * 2.1)}`,
            pin: true,
            pinSpacing: true,
            scrub: 0.6,
            anticipatePin: 1,
            invalidateOnRefresh: true
          }
        });

        diveTimeline
          .fromTo(screen,
            { scale: 0.78, y: 110, rotation: -1.5 },
            { scale: 1, y: 0, rotation: 0, ease: 'power2.out', duration: 0.42 },
            0
          )
          .to(diveCopy, { y: -70, autoAlpha: 0, ease: 'power1.in', duration: 0.28 }, 0.08)
          .to(ghost, { autoAlpha: 0.22, duration: 0.6 }, 0.12)
          .to([chrome, caption].filter(Boolean), { autoAlpha: 0, duration: 0.18 }, 0.46)
          .to(screen, { scale: finalScale, y: finalY, rotation: 0, ease: 'power2.inOut', duration: 0.58 }, 0.42)
          .fromTo(hint,
            { autoAlpha: 0, y: 22 },
            { autoAlpha: 1, y: 0, duration: 0.16 },
            0.84
          );

        window.setTimeout(() => {
          ScrollTrigger.sort();
          ScrollTrigger.refresh();
        }, 260);

        return () => {
          dive.classList.remove('dive-enhanced');
          window.setTimeout(() => {
            ScrollTrigger.sort();
            ScrollTrigger.refresh();
          }, 260);
        };
      });
    }

    /* Banner poster parallax */
    const bannerImage = document.querySelector('.banner-frame img');
    if (bannerImage) {
      gsap.fromTo(bannerImage,
        { scale: 1.12, yPercent: -3 },
        {
          scale: 1.02,
          yPercent: 3,
          ease: 'none',
          scrollTrigger: {
            trigger: '.banner-band',
            start: 'top bottom',
            end: 'bottom top',
            scrub: true
          }
        }
      );
    }

    /* Manifesto: phrases fill from muted to ink as you scroll */
    const phrases = gsap.utils.toArray('.mf-phrase');
    if (phrases.length) {
      gsap.set(phrases, { opacity: 0.14 });
      gsap.to(phrases, {
        opacity: 1,
        stagger: 0.18,
        ease: 'none',
        scrollTrigger: {
          trigger: '.manifesto-text',
          start: 'top 78%',
          end: 'bottom 56%',
          scrub: 0.5
        }
      });
    }

    /* Re-measure after fonts and late layout */
    const refresh = () => {
      ScrollTrigger.sort();
      ScrollTrigger.refresh();
    };
    if (document.fonts && document.fonts.ready) {
      document.fonts.ready.then(refresh).catch(() => {});
    }
    window.addEventListener('load', () => window.setTimeout(refresh, 60), { once: true });

    /* Pins change document flow; re-sort before re-measuring after viewport changes. */
    let resizeRefresh = 0;
    window.addEventListener('resize', () => {
      window.clearTimeout(resizeRefresh);
      resizeRefresh = window.setTimeout(refresh, 220);
    }, { passive: true });
  }

  window.addEventListener('DOMContentLoaded', () => {
    initTilt();
    initScrollMotion();
  });
})();
