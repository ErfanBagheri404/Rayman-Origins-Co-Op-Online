// Rayman Origins Online Co-Op — small vanilla JS
// - sticky header state, mobile nav
// - reveal-on-scroll for [data-reveal] (matches styles.css .js [data-reveal])
// - accessible tabs for the install methods
// - copy buttons on code blocks
// - optional public IP lookup via api.ipify.org
(function () {
  'use strict';

  var root = document.documentElement;

  /* ---------- header ---------- */
  var header = document.querySelector('.site-header');
  function onScroll() {
    if (header) header.classList.toggle('scrolled', window.scrollY > 10);
  }
  onScroll();
  window.addEventListener('scroll', onScroll, { passive: true });

  /* ---------- mobile nav ---------- */
  var navToggle = document.querySelector('.nav-toggle');
  var siteNav = document.getElementById('site-nav');
  if (navToggle && siteNav) {
    var setNav = function (open) {
      root.classList.toggle('nav-open', open);
      navToggle.setAttribute('aria-expanded', open ? 'true' : 'false');
    };
    navToggle.addEventListener('click', function () {
      setNav(!root.classList.contains('nav-open'));
    });
    siteNav.querySelectorAll('a').forEach(function (a) {
      a.addEventListener('click', function () { setNav(false); });
    });
    window.addEventListener('keydown', function (e) {
      if (e.key === 'Escape') setNav(false);
    });
    window.addEventListener('resize', function () {
      if (window.innerWidth > 900) setNav(false);
    });
  }

  /* ---------- reveal on scroll ---------- */
  var reveals = Array.prototype.slice.call(document.querySelectorAll('[data-reveal]'));
  var reduced = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  if ('IntersectionObserver' in window && !reduced) {
    var io = new IntersectionObserver(function (entries) {
      entries.forEach(function (entry) {
        if (entry.isIntersecting) {
          entry.target.classList.add('is-visible');
          io.unobserve(entry.target);
        }
      });
    }, { rootMargin: '0px 0px -8% 0px', threshold: 0.08 });
    reveals.forEach(function (el) { io.observe(el); });
  } else {
    reveals.forEach(function (el) { el.classList.add('is-visible'); });
  }

  /* ---------- install tabs ---------- */
  var tabs = Array.prototype.slice.call(document.querySelectorAll('[role="tab"]'));
  if (tabs.length) {
    var selectTab = function (tab, focus) {
      tabs.forEach(function (t) {
        var selected = t === tab;
        t.setAttribute('aria-selected', selected ? 'true' : 'false');
        t.tabIndex = selected ? 0 : -1;
        var panel = document.getElementById(t.getAttribute('aria-controls'));
        if (panel) panel.hidden = !selected;
      });
      if (focus) tab.focus();
    };
    tabs.forEach(function (tab, index) {
      tab.addEventListener('click', function () { selectTab(tab, false); });
      tab.addEventListener('keydown', function (e) {
        var next = null;
        if (e.key === 'ArrowRight' || e.key === 'ArrowDown') next = tabs[(index + 1) % tabs.length];
        else if (e.key === 'ArrowLeft' || e.key === 'ArrowUp') next = tabs[(index - 1 + tabs.length) % tabs.length];
        else if (e.key === 'Home') next = tabs[0];
        else if (e.key === 'End') next = tabs[tabs.length - 1];
        if (next) {
          e.preventDefault();
          selectTab(next, true);
        }
      });
    });
  }

  /* ---------- copy buttons ---------- */
  function copyText(text) {
    if (navigator.clipboard && navigator.clipboard.writeText) {
      return navigator.clipboard.writeText(text);
    }
    return new Promise(function (resolve, reject) {
      var ta = document.createElement('textarea');
      ta.value = text;
      ta.setAttribute('readonly', '');
      ta.style.position = 'fixed';
      ta.style.top = '-1000px';
      document.body.appendChild(ta);
      ta.select();
      try {
        if (document.execCommand('copy')) resolve();
        else reject(new Error('copy failed'));
      } catch (err) {
        reject(err);
      } finally {
        document.body.removeChild(ta);
      }
    });
  }

  document.querySelectorAll('.copy-btn').forEach(function (btn) {
    btn.addEventListener('click', function () {
      var block = btn.closest('.code-block');
      var code = block ? block.querySelector('pre code') || block.querySelector('pre') : null;
      if (!code) return;
      var original = btn.getAttribute('data-label') || btn.textContent;
      btn.setAttribute('data-label', original);
      copyText(code.textContent.trim()).then(function () {
        btn.textContent = 'Copied';
        window.setTimeout(function () { btn.textContent = original; }, 1200);
      }).catch(function () {
        btn.textContent = 'Failed';
        window.setTimeout(function () { btn.textContent = original; }, 1400);
      });
    });
  });

  /* ---------- public IP lookup ---------- */
  var ipBtn = document.getElementById('ip-lookup');
  var ipOutput = document.getElementById('ip-output');
  var ipText = document.getElementById('ip-text');
  if (ipBtn && ipOutput && ipText) {
    ipBtn.addEventListener('click', function () {
      var label = ipBtn.getAttribute('data-label') || ipBtn.textContent;
      ipBtn.setAttribute('data-label', label);
      ipBtn.disabled = true;
      ipBtn.textContent = 'Looking up...';
      ipOutput.textContent = 'Looking up your public IP...';
      ipText.textContent = '';

      var controller = typeof AbortController !== 'undefined' ? new AbortController() : null;
      var timer = window.setTimeout(function () {
        if (controller) controller.abort();
      }, 10000);

      var options = controller ? { signal: controller.signal } : {};
      fetch('https://api.ipify.org?format=json', options)
        .then(function (r) {
          if (!r.ok) throw new Error('lookup failed');
          return r.json();
        })
        .then(function (data) {
          if (!data || !data.ip) throw new Error('no ip');
          var ip = String(data.ip);
          ipOutput.textContent = 'Your public IP';
          ipText.textContent = ip;
          return copyText(ip).then(function () {
            ipOutput.textContent = 'Copied your public IP';
          }).catch(function () {
            ipOutput.textContent = 'Your public IP (copy it manually)';
          });
        })
        .catch(function () {
          ipOutput.textContent = 'Lookup unavailable — check your connection.';
          ipText.textContent = '';
        })
        .then(function () {
          window.clearTimeout(timer);
          ipBtn.disabled = false;
          ipBtn.textContent = label;
        });
    });
  }
})();
