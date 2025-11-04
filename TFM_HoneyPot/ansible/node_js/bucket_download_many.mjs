import { createClient } from '@supabase/supabase-js'
import fs from 'fs'
import path from 'path'

// Configuración directa (⚠️ service_role key hardcodeada para pruebas)
const SUPABASE_URL = ""
const SUPABASE_SERVICE_ROLE = ""
// role=service_role
const BUCKET = "HONEYPOT"
const LOCAL_DIR = ""

// Inicializa cliente
const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE)

// Asegura carpeta local
if (!fs.existsSync(LOCAL_DIR)) {
  fs.mkdirSync(LOCAL_DIR, { recursive: true })
}

async function downloadAllJson() {
  // 1. Listar objetos del bucket (puedes pasar prefix si quieres una subcarpeta)
  const { data: objects, error } = await supabase.storage
    .from(BUCKET)
    .list('', { limit: 1000 })  // '' = raíz del bucket, ajusta prefix si hace falta

  if (error) {
    console.error("❌ Error al listar objetos:", error.message, error)
    return
  }

  // 2. Filtrar los que acaban en .json
  const jsonFiles = objects.filter(obj => obj.name.endsWith('.json'))

  console.log(`📦 Encontrados ${jsonFiles.length} ficheros JSON en el bucket ${BUCKET}`)

  // 3. Descargar cada uno
  for (const obj of jsonFiles) {
    const { data, error: dlError } = await supabase.storage
      .from(BUCKET)
      .download(obj.name)

    if (dlError) {
      console.error(`❌ Error al descargar ${obj.name}:`, dlError.message)
      continue
    }

    // Convertir Blob → Buffer y guardar
    const buffer = Buffer.from(await data.arrayBuffer())
    const localPath = path.join(LOCAL_DIR, obj.name)
    fs.writeFileSync(localPath, buffer)

    console.log(`✅ Descargado ${obj.name} → ${localPath}`)
  }
}

downloadAllJson()
