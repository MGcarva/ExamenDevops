const API_URL = '/api/productos';

const form = document.getElementById('producto-form');
const idInput = document.getElementById('producto-id');
const nombreInput = document.getElementById('nombre');
const descripcionInput = document.getElementById('descripcion');
const precioInput = document.getElementById('precio');
const stockInput = document.getElementById('stock');
const cancelarBtn = document.getElementById('cancelar-edicion');
const tbody = document.querySelector('#tabla-productos tbody');

async function cargarProductos() {
  const res = await fetch(API_URL);
  const productos = await res.json();
  tbody.innerHTML = '';
  productos.forEach((p) => {
    const tr = document.createElement('tr');
    tr.innerHTML = `
      <td>${p.id}</td>
      <td>${p.nombre}</td>
      <td>${p.descripcion ?? ''}</td>
      <td>$${Number(p.precio).toFixed(2)}</td>
      <td>${p.stock}</td>
      <td>
        <button data-action="editar" data-id="${p.id}">Editar</button>
        <button data-action="eliminar" data-id="${p.id}">Eliminar</button>
      </td>`;
    tbody.appendChild(tr);
  });
}

function limpiarFormulario() {
  form.reset();
  idInput.value = '';
  cancelarBtn.hidden = true;
}

form.addEventListener('submit', async (e) => {
  e.preventDefault();
  const payload = {
    nombre: nombreInput.value,
    descripcion: descripcionInput.value,
    precio: parseFloat(precioInput.value),
    stock: parseInt(stockInput.value, 10),
  };

  const id = idInput.value;
  const url = id ? `${API_URL}/${id}` : API_URL;
  const method = id ? 'PUT' : 'POST';

  await fetch(url, {
    method,
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(payload),
  });

  limpiarFormulario();
  await cargarProductos();
});

cancelarBtn.addEventListener('click', limpiarFormulario);

tbody.addEventListener('click', async (e) => {
  const btn = e.target.closest('button');
  if (!btn) return;
  const { action, id } = btn.dataset;

  if (action === 'eliminar') {
    if (!confirm('¿Eliminar este producto?')) return;
    await fetch(`${API_URL}/${id}`, { method: 'DELETE' });
    await cargarProductos();
  }

  if (action === 'editar') {
    const res = await fetch(`${API_URL}/${id}`);
    const p = await res.json();
    idInput.value = p.id;
    nombreInput.value = p.nombre;
    descripcionInput.value = p.descripcion ?? '';
    precioInput.value = p.precio;
    stockInput.value = p.stock;
    cancelarBtn.hidden = false;
  }
});

cargarProductos();
