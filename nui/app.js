(() => {
  const MAP = {
    imgW: 4096,
    imgH: 6144,
    minX: -4140,
    maxX: 4860,
    minY: -5100,
    maxY: 8400,
  };

  const state = {
    open: false,
    view: 'map',
    locale: {},
    props: [],
    categories: [],
    defaultBlip: { show: true, sprite: 1, color: 3, scale: 0.7 },
    selectedId: null,
    editing: null,
    isNew: false,
    player: null,
    search: '',
    zoom: 0.2,
    pan: { x: 0, y: 0 },
    dragging: false,
    dragStart: null,
    minZoom: 0.1,
    catalog: {
      items: [],
      page: 1,
      maxPage: 1,
      total: 0,
      search: '',
      category: '',
      loading: false,
      loadedOnce: false,
    },
    searchTimer: null,
    catalogSearchTimer: null,
  };

  const el = {
    app: document.getElementById('app'),
    propList: document.getElementById('propList'),
    propCount: document.getElementById('propCount'),
    propSearch: document.getElementById('propSearch'),
    mapLayout: document.getElementById('mapLayout'),
    mapViewport: document.getElementById('mapViewport'),
    mapStage: document.getElementById('mapStage'),
    mapMarkers: document.getElementById('mapMarkers'),
    formPanel: document.getElementById('formPanel'),
    formTitle: document.getElementById('formTitle'),
    formSub: document.getElementById('formSub'),
    catalogGrid: document.getElementById('catalogGrid'),
    catalogSearch: document.getElementById('catalogSearch'),
    catalogCategory: document.getElementById('catalogCategory'),
    catalogStatus: document.getElementById('catalogStatus'),
    catalogPageLabel: document.getElementById('catalogPageLabel'),
    catalogPrev: document.getElementById('catalogPrev'),
    catalogNext: document.getElementById('catalogNext'),
    topTitle: document.getElementById('topTitle'),
    topSub: document.getElementById('topSub'),
    viewMap: document.getElementById('viewMap'),
    viewProps: document.getElementById('viewProps'),
    fLabel: document.getElementById('fLabel'),
    fModel: document.getElementById('fModel'),
    fCategory: document.getElementById('fCategory'),
    fX: document.getElementById('fX'),
    fY: document.getElementById('fY'),
    fZ: document.getElementById('fZ'),
    fHeading: document.getElementById('fHeading'),
    fFreeze: document.getElementById('fFreeze'),
    fCollision: document.getElementById('fCollision'),
    fEnabled: document.getElementById('fEnabled'),
    fShowBlip: document.getElementById('fShowBlip'),
    fBlipSprite: document.getElementById('fBlipSprite'),
    fBlipColor: document.getElementById('fBlipColor'),
    fBlipScale: document.getElementById('fBlipScale'),
  };

  function t(key, ...args) {
    let value = state.locale[key] || key;
    if (args.length) {
      let i = 0;
      value = value.replace(/%[sd]/g, () => String(args[i++]));
    }
    return value;
  }

  function applyI18n() {
    document.querySelectorAll('[data-i18n]').forEach((node) => {
      const key = node.getAttribute('data-i18n');
      if (key) node.textContent = t(key);
    });
    document.querySelectorAll('[data-i18n-placeholder]').forEach((node) => {
      const key = node.getAttribute('data-i18n-placeholder');
      if (key) node.setAttribute('placeholder', t(key));
    });
    document.querySelectorAll('[data-i18n-title]').forEach((node) => {
      const key = node.getAttribute('data-i18n-title');
      if (key) node.setAttribute('title', t(key));
    });
  }

  function resourceName() {
    try {
      return typeof GetParentResourceName === 'function'
        ? GetParentResourceName()
        : 'm-PropCreator';
    } catch (_) {
      return 'm-PropCreator';
    }
  }

  async function fetchNui(event, data = {}) {
    const res = await fetch(`https://${resourceName()}/${event}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json; charset=UTF-8' },
      body: JSON.stringify(data),
    });
    try {
      return await res.json();
    } catch (_) {
      return null;
    }
  }

  async function serverCallback(name, payload) {
    return fetchNui('nuiCallback', { name, payload });
  }

  function gtaToImg(x, y) {
    const gx = Math.max(MAP.minX, Math.min(MAP.maxX, x));
    const gy = Math.max(MAP.minY, Math.min(MAP.maxY, y));
    const mapX = ((gx - MAP.minX) / (MAP.maxX - MAP.minX)) * MAP.imgW;
    const mapY = ((gy - MAP.minY) / (MAP.maxY - MAP.minY)) * MAP.imgH;
    return { px: mapX, py: MAP.imgH - mapY };
  }

  function coverZoomForCanvas(w, h) {
    if (w < 32 || h < 32) return 0.1;
    const zx = w / MAP.imgW;
    const zy = h / MAP.imgH;
    return Math.min(1.4, Math.max(0.06, Math.max(zx, zy)));
  }

  function clampPan(pan, zoom, viewportW, viewportH) {
    const mapW = MAP.imgW * zoom;
    const mapH = MAP.imgH * zoom;
    const clampAxis = (value, mapSize, viewSize) => {
      if (mapSize <= viewSize) return (viewSize - mapSize) / 2;
      const min = viewSize - mapSize;
      return Math.max(min, Math.min(0, value));
    };
    return {
      x: clampAxis(pan.x, mapW, viewportW),
      y: clampAxis(pan.y, mapH, viewportH),
    };
  }

  function applyTransform() {
    const rect = el.mapViewport.getBoundingClientRect();
    state.minZoom = coverZoomForCanvas(rect.width, rect.height);
    state.zoom = Math.max(state.minZoom, Math.min(0.85, state.zoom));
    state.pan = clampPan(state.pan, state.zoom, rect.width, rect.height);
    el.mapStage.style.transform = `translate(${state.pan.x}px, ${state.pan.y}px) scale(${state.zoom})`;
  }

  function centerOnGta(x, y, targetZoom) {
    const rect = el.mapViewport.getBoundingClientRect();
    if (targetZoom) state.zoom = targetZoom;
    applyTransform();
    const { px, py } = gtaToImg(x, y);
    state.pan = {
      x: rect.width / 2 - px * state.zoom,
      y: rect.height / 2 - py * state.zoom,
    };
    applyTransform();
  }

  function filteredProps() {
    const q = state.search.trim().toLowerCase();
    if (!q) return state.props;
    return state.props.filter((p) =>
      [p.label, p.model, p.category, p.id]
        .filter(Boolean)
        .some((v) => String(v).toLowerCase().includes(q))
    );
  }

  function escapeHtml(str) {
    return String(str ?? '')
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  function renderList() {
    const list = filteredProps();
    el.propCount.textContent = String(state.props.length);
    if (!list.length) {
      el.propList.innerHTML = `<div class="empty-state">${escapeHtml(t('ui_none_spawned'))}</div>`;
      return;
    }
    el.propList.innerHTML = list
      .map(
        (p) => `
      <button class="entity-item ${state.selectedId === p.id ? 'active' : ''}" data-id="${p.id}" type="button">
        <span class="entity-dot ${p.enabled === false ? 'off' : ''}"></span>
        <span class="entity-meta">
          <strong>${escapeHtml(p.label || p.model)}</strong>
          <small>${escapeHtml(p.model || '')}</small>
        </span>
      </button>`
      )
      .join('');
  }

  function renderMarkers() {
    const markers = [];
    for (const p of state.props) {
      const { px, py } = gtaToImg(p.x, p.y);
      markers.push(`
        <button class="map-marker ${state.selectedId === p.id ? 'selected' : ''}"
          data-id="${escapeHtml(p.id)}" type="button" style="left:${px}px;top:${py}px"
          title="${escapeHtml(p.label || p.model)}">
          <i class="fa-solid fa-cube"></i>
        </button>`);
    }
    if (state.player) {
      const { px, py } = gtaToImg(state.player.x, state.player.y);
      markers.push(`<div class="map-marker player" id="playerMarker" style="left:${px}px;top:${py}px" title="You"></div>`);
    }
    el.mapMarkers.innerHTML = markers.join('');
  }

  function updatePlayerMarker() {
    if (!state.player || !el.mapMarkers) return;
    let marker = document.getElementById('playerMarker');
    const { px, py } = gtaToImg(state.player.x, state.player.y);
    if (!marker) {
      marker = document.createElement('div');
      marker.className = 'map-marker player';
      marker.id = 'playerMarker';
      marker.title = 'You';
      el.mapMarkers.appendChild(marker);
    }
    marker.style.left = `${px}px`;
    marker.style.top = `${py}px`;
  }

  function renderCategoryOptions() {
    const allLabel = t('ui_props_all_categories');
    const options = [`<option value="">${escapeHtml(allLabel)}</option>`];
    for (const cat of state.categories || []) {
      options.push(`<option value="${escapeHtml(cat)}">${escapeHtml(cat)}</option>`);
    }
    el.catalogCategory.innerHTML = options.join('');
    el.catalogCategory.value = state.catalog.category || '';
  }

  function renderCatalog() {
    const { items, loading, page, maxPage, total } = state.catalog;
    el.catalogPrev.disabled = loading || page <= 1;
    el.catalogNext.disabled = loading || page >= maxPage;
    el.catalogPageLabel.textContent = t('ui_page', page, maxPage);

    if (loading) {
      el.catalogStatus.textContent = t('ui_props_loading');
    } else {
      el.catalogStatus.textContent = t('ui_results', total ?? items.length);
    }

    if (loading && !items.length) {
      el.catalogGrid.innerHTML = `<div class="empty-state">${escapeHtml(t('ui_props_loading'))}</div>`;
      return;
    }

    if (!items.length) {
      el.catalogGrid.innerHTML = `<div class="empty-state">${escapeHtml(t('ui_props_empty'))}</div>`;
      return;
    }

    el.catalogGrid.innerHTML = items
      .map((item, index) => {
        const img = item.image || '';
        return `
        <article class="catalog-card" data-index="${index}">
          <div class="catalog-thumb">
            ${
              img
                ? `<img src="${escapeHtml(img)}" alt="${escapeHtml(item.model)}" loading="lazy" onerror="this.style.display='none';this.nextElementSibling.classList.remove('hidden')" />
                   <i class="fa-solid fa-box thumb-fallback hidden"></i>`
                : `<i class="fa-solid fa-box thumb-fallback"></i>`
            }
          </div>
          <div class="catalog-card-body">
            <strong>${escapeHtml(item.model)}</strong>
            <span class="cat">${escapeHtml(item.category || 'other')}</span>
            <div class="catalog-card-actions">
              <button class="btn primary btn-use" type="button" data-index="${index}">
                <i class="fa-solid fa-check"></i> ${escapeHtml(t('ui_props_use'))}
              </button>
            </div>
          </div>
        </article>`;
      })
      .join('');
  }

  function blankProp(partial = {}) {
    const d = state.defaultBlip || {};
    return {
      id: null,
      label: partial.label || '',
      model: partial.model || '',
      category: partial.category || 'general',
      x: partial.x ?? 0,
      y: partial.y ?? 0,
      z: partial.z ?? 0,
      heading: partial.heading ?? 0,
      freeze: partial.freeze !== false,
      collision: partial.collision !== false,
      enabled: partial.enabled !== false,
      show_blip: partial.show_blip ?? d.show !== false,
      blip_sprite: partial.blip_sprite ?? d.sprite ?? 1,
      blip_color: partial.blip_color ?? d.color ?? 3,
      blip_scale: partial.blip_scale ?? d.scale ?? 0.7,
    };
  }

  function fillForm(prop) {
    el.fLabel.value = prop.label || '';
    el.fModel.value = prop.model || '';
    el.fCategory.value = prop.category || 'general';
    el.fX.value = Number(prop.x || 0).toFixed(2);
    el.fY.value = Number(prop.y || 0).toFixed(2);
    el.fZ.value = Number(prop.z || 0).toFixed(2);
    el.fHeading.value = Number(prop.heading || 0).toFixed(1);
    el.fFreeze.checked = prop.freeze !== false;
    el.fCollision.checked = prop.collision !== false;
    el.fEnabled.checked = prop.enabled !== false;
    el.fShowBlip.checked = prop.show_blip !== false;
    el.fBlipSprite.value = prop.blip_sprite ?? 1;
    el.fBlipColor.value = prop.blip_color ?? 3;
    el.fBlipScale.value = prop.blip_scale ?? 0.7;
  }

  function readForm() {
    return {
      id: state.editing?.id || null,
      label: el.fLabel.value.trim() || el.fModel.value.trim(),
      model: el.fModel.value.trim(),
      category: el.fCategory.value.trim() || 'general',
      x: Number(el.fX.value) || 0,
      y: Number(el.fY.value) || 0,
      z: Number(el.fZ.value) || 0,
      heading: Number(el.fHeading.value) || 0,
      freeze: el.fFreeze.checked,
      collision: el.fCollision.checked,
      enabled: el.fEnabled.checked,
      show_blip: el.fShowBlip.checked,
      blip_sprite: Number(el.fBlipSprite.value) || 1,
      blip_color: Number(el.fBlipColor.value) || 3,
      blip_scale: Number(el.fBlipScale.value) || 0.7,
    };
  }

  function openForm(prop, isNew = false) {
    state.editing = prop;
    state.isNew = isNew;
    state.selectedId = prop.id || null;
    fillForm(prop);
    el.formTitle.textContent = isNew ? t('ui_form_new') : t('ui_form_edit');
    el.formSub.textContent = isNew ? t('ui_form_new_sub') : prop.model || t('ui_form_edit_sub');
    el.formPanel.classList.remove('hidden');
    el.mapLayout.classList.add('form-open');
    document.getElementById('btnDelete').style.display = isNew ? 'none' : '';
    document.getElementById('btnTeleport').style.display = isNew ? 'none' : '';
    renderList();
    renderMarkers();
    requestAnimationFrame(() => {
      applyTransform();
      if (prop.x || prop.y) centerOnGta(prop.x, prop.y, Math.max(state.zoom, 0.28));
    });
  }

  function closeForm() {
    state.editing = null;
    state.isNew = false;
    state.selectedId = null;
    el.formPanel.classList.add('hidden');
    el.mapLayout.classList.remove('form-open');
    renderList();
    renderMarkers();
    requestAnimationFrame(applyTransform);
  }

  function useCatalogItem(item) {
    if (!item) return;
    setView('map');
    openForm(
      blankProp({
        label: item.model,
        model: item.model,
        category: item.category || 'general',
        x: state.player?.x || 0,
        y: state.player?.y || 0,
        z: state.player?.z || 0,
        heading: state.player?.heading || 0,
      }),
      true
    );
  }

  async function loadCatalog(page = state.catalog.page) {
    state.catalog.loading = true;
    state.catalog.page = page;
    renderCatalog();

    const result = await serverCallback('browseCatalog', {
      search: state.catalog.search,
      category: state.catalog.category,
      page,
    });

    state.catalog.loading = false;
    state.catalog.loadedOnce = true;

    if (!result?.ok) {
      state.catalog.items = [];
      state.catalog.maxPage = 1;
      state.catalog.total = 0;
      el.catalogStatus.textContent = result?.error || t('error_catalog_failed');
      renderCatalog();
      return;
    }

    state.catalog.items = Array.isArray(result.items) ? result.items : [];
    state.catalog.page = result.page || page;
    state.catalog.maxPage = result.maxPage || 1;
    state.catalog.total = Number(result.total) || state.catalog.items.length;
    if (Array.isArray(result.categories) && result.categories.length) {
      state.categories = result.categories;
      renderCategoryOptions();
    }
    renderCatalog();
  }

  function setView(view) {
    state.view = view;
    document.querySelectorAll('.nav-btn').forEach((btn) => {
      btn.classList.toggle('active', btn.dataset.view === view);
    });
    el.viewMap.classList.toggle('active', view === 'map');
    el.viewProps.classList.toggle('active', view === 'props');

    if (view === 'map') {
      el.topTitle.textContent = t('ui_map_title');
      el.topSub.textContent = t('ui_map_sub');
      requestAnimationFrame(applyTransform);
    } else {
      el.topTitle.textContent = t('ui_props_title');
      el.topSub.textContent = t('ui_props_sub');
      if (!state.catalog.loadedOnce) loadCatalog(1);
      else renderCatalog();
    }
  }

  function openAdmin(data) {
    state.open = true;
    state.props = Array.isArray(data?.props) ? data.props : [];
    state.categories = Array.isArray(data?.categories) ? data.categories : [];
    state.defaultBlip = data?.defaultBlip || state.defaultBlip;
    state.locale = data?.locale || {};
    state.catalog.loadedOnce = false;
    state.catalog.items = [];
    state.catalog.page = 1;
    state.catalog.search = '';
    state.catalog.category = '';
    el.catalogSearch.value = '';
    el.app.classList.remove('hidden');
    applyI18n();
    renderCategoryOptions();
    setView('map');
    closeForm();
    renderList();
    renderMarkers();
    requestAnimationFrame(() => {
      applyTransform();
      if (state.player) centerOnGta(state.player.x, state.player.y, 0.22);
      else {
        const rect = el.mapViewport.getBoundingClientRect();
        state.zoom = coverZoomForCanvas(rect.width, rect.height);
        state.pan = { x: 0, y: 0 };
        applyTransform();
      }
    });
  }

  function closeAdmin() {
    state.open = false;
    el.app.classList.add('hidden');
    fetchNui('close');
  }

  // Events
  document.querySelectorAll('.nav-btn').forEach((btn) => {
    btn.addEventListener('click', () => setView(btn.dataset.view));
  });

  document.getElementById('btnClose').addEventListener('click', closeAdmin);
  document.getElementById('btnCloseForm').addEventListener('click', closeForm);

  document.getElementById('btnNewProp').addEventListener('click', () => {
    setView('map');
    openForm(
      blankProp({
        x: state.player?.x || 0,
        y: state.player?.y || 0,
        z: state.player?.z || 0,
        heading: state.player?.heading || 0,
      }),
      true
    );
  });

  el.propSearch.addEventListener('input', () => {
    state.search = el.propSearch.value;
    renderList();
  });

  el.propList.addEventListener('click', (e) => {
    const item = e.target.closest('.entity-item');
    if (!item) return;
    const prop = state.props.find((p) => p.id === item.dataset.id);
    if (prop) {
      setView('map');
      openForm({ ...prop }, false);
    }
  });

  el.mapMarkers.addEventListener('click', (e) => {
    const marker = e.target.closest('.map-marker[data-id]');
    if (!marker) return;
    e.preventDefault();
    e.stopPropagation();
    const prop = state.props.find((p) => p.id === marker.dataset.id);
    if (prop) {
      setView('map');
      openForm({ ...prop }, false);
    }
  });

  el.mapMarkers.addEventListener('mousedown', (e) => {
    if (e.target.closest('.map-marker[data-id]')) {
      e.stopPropagation();
    }
  });

  el.catalogGrid.addEventListener('click', (e) => {
    const useBtn = e.target.closest('.btn-use');
    if (!useBtn) return;
    const item = state.catalog.items[Number(useBtn.dataset.index)];
    if (item) useCatalogItem(item);
  });

  el.catalogSearch.addEventListener('input', () => {
    clearTimeout(state.catalogSearchTimer);
    state.catalogSearchTimer = setTimeout(() => {
      state.catalog.search = el.catalogSearch.value.trim();
      loadCatalog(1);
    }, 350);
  });

  el.catalogCategory.addEventListener('change', () => {
    state.catalog.category = el.catalogCategory.value;
    loadCatalog(1);
  });

  document.getElementById('catalogRefresh').addEventListener('click', () => loadCatalog(state.catalog.page));
  el.catalogPrev.addEventListener('click', () => {
    if (state.catalog.page > 1) loadCatalog(state.catalog.page - 1);
  });
  el.catalogNext.addEventListener('click', () => {
    if (state.catalog.page < state.catalog.maxPage) loadCatalog(state.catalog.page + 1);
  });

  document.getElementById('btnPlace').addEventListener('click', async () => {
    const model = el.fModel.value.trim();
    if (!model) {
      el.fModel.focus();
      return;
    }
    const result = await fetchNui('startPlacement', {
      model,
      heading: Number(el.fHeading.value) || 0,
    });
    if (result?.ok) {
      el.fX.value = Number(result.x).toFixed(2);
      el.fY.value = Number(result.y).toFixed(2);
      el.fZ.value = Number(result.z).toFixed(2);
      el.fHeading.value = Number(result.heading).toFixed(1);
      centerOnGta(result.x, result.y, Math.max(state.zoom, 0.3));
    }
  });

  document.getElementById('btnSave').addEventListener('click', async () => {
    const payload = readForm();
    if (!payload.model) {
      el.fModel.focus();
      return;
    }
    const result = await serverCallback('saveProp', payload);
    if (!result?.ok) return;
    state.props = Array.isArray(result.props) ? result.props : state.props;
    const saved = state.props.find((p) => p.id === result.id) || payload;
    openForm({ ...saved, id: result.id }, false);
    renderList();
    renderMarkers();
  });

  document.getElementById('btnDelete').addEventListener('click', async () => {
    if (!state.editing?.id) return;
    const result = await serverCallback('deleteProp', state.editing.id);
    if (!result?.ok) return;
    state.props = Array.isArray(result.props)
      ? result.props
      : state.props.filter((p) => p.id !== state.editing.id);
    closeForm();
    renderList();
    renderMarkers();
  });

  document.getElementById('btnTeleport').addEventListener('click', async () => {
    const payload = readForm();
    await fetchNui('teleportToProp', {
      x: payload.x,
      y: payload.y,
      z: payload.z,
      heading: payload.heading,
    });
  });

  el.mapViewport.addEventListener('mousedown', (e) => {
    if (e.button !== 0) return;
    if (e.target.closest('.map-marker')) return;
    state.dragging = true;
    state.dragStart = { x: e.clientX - state.pan.x, y: e.clientY - state.pan.y };
    el.mapViewport.classList.add('dragging');
  });

  window.addEventListener('mousemove', (e) => {
    if (!state.dragging || !state.dragStart) return;
    state.pan = { x: e.clientX - state.dragStart.x, y: e.clientY - state.dragStart.y };
    applyTransform();
  });

  window.addEventListener('mouseup', () => {
    state.dragging = false;
    state.dragStart = null;
    el.mapViewport.classList.remove('dragging');
  });

  el.mapViewport.addEventListener(
    'wheel',
    (e) => {
      e.preventDefault();
      const rect = el.mapViewport.getBoundingClientRect();
      const mx = e.clientX - rect.left;
      const my = e.clientY - rect.top;
      const before = state.zoom;
      const factor = e.deltaY < 0 ? 1.12 : 1 / 1.12;
      state.zoom = Math.max(state.minZoom, Math.min(0.85, state.zoom * factor));
      state.pan.x = mx - ((mx - state.pan.x) / before) * state.zoom;
      state.pan.y = my - ((my - state.pan.y) / before) * state.zoom;
      applyTransform();
    },
    { passive: false }
  );

  window.addEventListener('keydown', (e) => {
    if (!state.open) return;
    if (e.key === 'Escape') {
      if (state.editing) closeForm();
      else closeAdmin();
    }
  });

  window.addEventListener('resize', () => {
    if (state.open && state.view === 'map') applyTransform();
  });

  window.addEventListener('message', (event) => {
    const { action, data } = event.data || {};
    if (action === 'openAdmin') openAdmin(data || {});
    if (action === 'closeAdmin') {
      state.open = false;
      el.app.classList.add('hidden');
    }
    if (action === 'adminPlayerPosition') {
      state.player = data;
      if (state.open && state.view === 'map') updatePlayerMarker();
    }
    if (action === 'adminPlacementUi') {
      if (data?.visible) el.app.classList.remove('hidden');
      else el.app.classList.add('hidden');
    }
  });
})();
