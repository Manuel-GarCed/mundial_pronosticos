const fs = require('fs');
const path = require('path');
const { parse } = require('csv-parse/sync');
const { initializeApp, cert } = require('firebase-admin/app');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');

const serviceAccount = require('../serviceAccountKey.json');

initializeApp({
  credential: cert(serviceAccount),
});

const db = getFirestore();

const csvPath = path.join(
  __dirname,
  '..',
  'data',
  'partidos_mundial_2026_grupos_ecuador.csv'
);

function validarCampo(row, campo) {
  if (!row[campo] || row[campo].toString().trim() === '') {
    throw new Error(`Campo vacío: ${campo} en partido ${row.id || 'sin ID'}`);
  }
}

function banderaUrl(codigo) {
  const limpio = codigo.toString().trim().toLowerCase();
  return `https://flagcdn.com/w40/${limpio}.png`;
}

async function importarPartidos() {
  if (!fs.existsSync(csvPath)) {
    throw new Error(`No se encontró el CSV en: ${csvPath}`);
  }

  const contenido = fs.readFileSync(csvPath, 'utf8');

  const rows = parse(contenido, {
    columns: true,
    skip_empty_lines: true,
    trim: true,
  });

  console.log(`Partidos encontrados en CSV: ${rows.length}`);

  const ids = new Set();
  let batch = db.batch();
  let contadorBatch = 0;
  let totalImportados = 0;

  for (const row of rows) {
    validarCampo(row, 'id');
    validarCampo(row, 'numeroPartido');
    validarCampo(row, 'fechaEcuador');
    validarCampo(row, 'horaEcuador');
    validarCampo(row, 'equipoLocal');
    validarCampo(row, 'codigoLocal');
    validarCampo(row, 'equipoVisitante');
    validarCampo(row, 'codigoVisitante');
    validarCampo(row, 'fase');
    validarCampo(row, 'sede');
    validarCampo(row, 'estadio');
    validarCampo(row, 'estado');

    const id = row.id.trim();

    if (ids.has(id)) {
      throw new Error(`ID duplicado en CSV: ${id}`);
    }

    ids.add(id);

    const codigoLocal = row.codigoLocal.trim().toLowerCase();
    const codigoVisitante = row.codigoVisitante.trim().toLowerCase();

    const partido = {
      id,
      numeroPartido: Number(row.numeroPartido),

      fechaEcuador: row.fechaEcuador,
      horaEcuador: row.horaEcuador,

      // Campos compatibles con la app actual
      fecha: row.fechaEcuador,
      hora: row.horaEcuador,

      equipoLocal: row.equipoLocal,
      codigoLocal,
      banderaLocalUrl: banderaUrl(codigoLocal),

      equipoVisitante: row.equipoVisitante,
      codigoVisitante,
      banderaVisitanteUrl: banderaUrl(codigoVisitante),

      fase: row.fase,
      grupo: row.grupo || '',
      sede: row.sede,
      estadio: row.estadio,
      estado: row.estado,

      actualizadoEn: FieldValue.serverTimestamp(),
    };

    const ref = db.collection('partidos').doc(id);
    batch.set(ref, partido, { merge: true });

    contadorBatch++;
    totalImportados++;

    if (contadorBatch >= 400) {
      await batch.commit();
      batch = db.batch();
      contadorBatch = 0;
    }
  }

  if (contadorBatch > 0) {
    await batch.commit();
  }

  console.log(`Importación completada. Partidos importados: ${totalImportados}`);
}

importarPartidos()
  .then(() => {
    console.log('Listo.');
    process.exit(0);
  })
  .catch((error) => {
    console.error('Error al importar partidos:', error);
    process.exit(1);
  });