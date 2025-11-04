import { createClient } from '@supabase/supabase-js'
import fs from 'fs'

// URL de tu proyecto y service_role key directamente en el script
const SUPABASE_URL = ""
const SUPABASE_SERVICE_ROLE = ""

// Inicializa cliente con service_role (ignora RLS)
const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE)

// Fichero remoto y local
const bucketName = ""            // nombre exacto del bucket
const remoteKey = ""      // ruta dentro del bucket
const localPath = ""

// Función para descargar
async function downloadFile() {
  const { data, error } = await supabase.storage
    .from(bucketName)
    .download(remoteKey)

  if (error) {
    console.error("❌ Error al descargar:", error.message, error)
  } else {
    // data es un Blob, conviértelo en Buffer para Node
    const buffer = Buffer.from(await data.arrayBuffer())
    fs.writeFileSync(localPath, buffer)
    console.log(`✅ Descarga correcta. Guardado en ${localPath}`)
  }
}

// Ejecuta la descarga
downloadFile()
