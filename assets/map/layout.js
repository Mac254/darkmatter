"use strict";

const Layout = (() => {
  const cardWidth = 208;
  const cardHeight = 60;
  const columnGap = 120;
  const rowGap = 26;

  const inOrder = (nodes, links) => {
    const left = new Set(nodes);
    const balance = (id) =>
      links.reduce((sum, link) => {
        if (!left.has(link.from) || !left.has(link.to)) return sum;
        return sum + (link.from === id ? link.count : 0) - (link.to === id ? link.count : 0);
      }, 0);
    const order = [];
    while (left.size) {
      const next = [...left].reduce((best, id) => (balance(id) > balance(best) ? id : best));
      order.push(next);
      left.delete(next);
    }
    return new Map(order.map((id, place) => [id, place]));
  };

  const layered = (nodes, links) => {
    const place = inOrder(nodes, links);
    const forward = links.map((link) => ({ ...link, back: place.get(link.from) > place.get(link.to) }));
    const layer = new Map(nodes.map((id) => [id, 0]));
    const sorted = [...nodes].sort((a, b) => place.get(a) - place.get(b));
    for (const id of sorted) {
      for (const link of forward) {
        const [from, to] = link.back ? [link.to, link.from] : [link.from, link.to];
        if (from === id) layer.set(to, Math.max(layer.get(to), layer.get(id) + 1));
      }
    }
    const columns = [];
    const slots = new Map();
    const put = (key, column, real) => {
      columns[column] ??= [];
      const slot = { key, column, real, near: [] };
      columns[column].push(slot);
      slots.set(key, slot);
      return slot;
    };
    for (const id of sorted) put(id, layer.get(id), true);
    const routes = forward.map((link, number) => {
      const [first, last] = link.back ? [link.to, link.from] : [link.from, link.to];
      const route = [slots.get(first)];
      for (let column = layer.get(first) + 1; column < layer.get(last); column++) {
        route.push(put(`${number}:${column}`, column, false));
      }
      route.push(slots.get(last));
      for (let step = 1; step < route.length; step++) {
        route[step].near.push(route[step - 1]);
        route[step - 1].near.push(route[step]);
      }
      return { ...link, route };
    });
    for (const column of columns) column.forEach((slot, row) => (slot.row = row));
    for (let sweep = 0; sweep < 12; sweep++) {
      const side = sweep % 2 ? 1 : -1;
      for (const column of sweep % 2 ? [...columns].reverse() : columns) {
        for (const slot of column) {
          const near = slot.near.filter((other) => other.column === slot.column + side);
          slot.wish = near.length ? near.reduce((sum, other) => sum + other.row / columns[other.column].length, 0) / near.length : slot.row / column.length;
        }
        column.sort((a, b) => a.wish - b.wish);
        column.forEach((slot, row) => (slot.row = row));
      }
    }
    columns.forEach((column, number) => {
      const heights = column.map((slot) => (slot.real ? cardHeight : 14));
      const total = heights.reduce((sum, height) => sum + height + rowGap, -rowGap);
      let y = -total / 2;
      column.forEach((slot, row) => {
        slot.x = number * (cardWidth + columnGap);
        slot.y = y + (heights[row] - cardHeight) / 2;
        y += heights[row] + rowGap;
      });
    });
    return { spots: new Map(nodes.map((id) => [id, { x: slots.get(id).x, y: slots.get(id).y }])), routes };
  };

  const quadtree = (points) => {
    let minX = Infinity;
    let minY = Infinity;
    let maxX = -Infinity;
    let maxY = -Infinity;
    for (const point of points) {
      minX = Math.min(minX, point.x);
      minY = Math.min(minY, point.y);
      maxX = Math.max(maxX, point.x);
      maxY = Math.max(maxY, point.y);
    }
    const make = (x, y, size) => ({ x, y, size, mass: 0, cx: 0, cy: 0, point: null, parts: null });
    const root = make(minX, minY, Math.max(maxX - minX, maxY - minY, 1) + 1);
    const add = (cell, point, depth) => {
      cell.cx = (cell.cx * cell.mass + point.x) / (cell.mass + 1);
      cell.cy = (cell.cy * cell.mass + point.y) / (cell.mass + 1);
      cell.mass++;
      if (cell.mass === 1) {
        cell.point = point;
        return;
      }
      if (depth > 24) return;
      const half = cell.size / 2;
      const descend = (moved) => {
        const across = moved.x >= cell.x + half ? 1 : 0;
        const down = moved.y >= cell.y + half ? 1 : 0;
        const part = across + down * 2;
        cell.parts[part] ??= make(cell.x + across * half, cell.y + down * half, half);
        add(cell.parts[part], moved, depth + 1);
      };
      if (!cell.parts) {
        cell.parts = [null, null, null, null];
        descend(cell.point);
        cell.point = null;
      }
      descend(point);
    };
    for (const point of points) add(root, point, 0);
    return root;
  };

  const simulation = (points, links, homes) => {
    let heat = 1;
    const step = () => {
      const tree = quadtree(points);
      const stack = [];
      for (const point of points) {
        stack.push(tree);
        while (stack.length) {
          const cell = stack.pop();
          if (cell.point === point) continue;
          const dx = point.x - cell.cx;
          const dy = point.y - cell.cy;
          const distance = Math.max(dx * dx + dy * dy, 30);
          if (cell.parts && (cell.size * cell.size) / distance > 0.8) {
            for (const part of cell.parts) if (part) stack.push(part);
          } else {
            const push = (heat * 130 * cell.mass) / distance;
            point.vx += dx * push;
            point.vy += dy * push;
          }
        }
      }
      for (const [from, to] of links) {
        const dx = to.x - from.x;
        const dy = to.y - from.y;
        const length = Math.hypot(dx, dy) || 1;
        const pull = (((length - 50) / length) * heat * 0.35) / Math.min(from.degree, to.degree);
        const share = from.degree / (from.degree + to.degree);
        to.vx -= dx * pull * share;
        to.vy -= dy * pull * share;
        from.vx += dx * pull * (1 - share);
        from.vy += dy * pull * (1 - share);
      }
      for (const point of points) {
        const home = homes[point.area];
        point.vx += (home.x - point.x) * 0.06 * heat;
        point.vy += (home.y - point.y) * 0.06 * heat;
        if (!point.held) {
          point.x += point.vx;
          point.y += point.vy;
        }
        point.vx *= 0.58;
        point.vy *= 0.58;
      }
      heat *= 0.977;
    };
    return { step, resting: () => heat < 0.01, warm: () => (heat = Math.max(heat, 0.25)) };
  };

  return { cardWidth, cardHeight, columnGap, rowGap, layered, simulation };
})();
