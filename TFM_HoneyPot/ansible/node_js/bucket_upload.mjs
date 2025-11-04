import { createClient } from '@supabase/supabase-js'
import fs from 'fs'
import os from 'os'

// URL de tu proyecto y service_role key directamente en el script
const SUPABASE_URL = ""
const SUPABASE_SERVICE_ROLE = ""

// Inicializa cliente con service_role (ignora RLS)
const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE)

// Fichero local a subir
const filePath = "/home/ubuntu/cowrie/cowrie.json"
const fileBuffer = fs.readFileSync(filePath)

// Hostname “seguro” para usar en el nombre de objeto
const rawHost = os.hostname()
const safeHost = rawHost.replace(/[^a-zA-Z0-9-_]/g, '-').slice(0, 64)


// Nombre remoto dinámico, ejemplo: "mi-vps-cowrie.json"
const remoteKey = `${safeHost}-cowrie.json`

// Función para subir
async function uploadFile(buffer) {
  const { data, error } = await supabase.storage
    .from("HONEYPOT") // nombre exacto del bucket
    .upload(remoteKey, buffer, {
      contentType: "application/json",
      upsert: true, // sobrescribe si ya existe
    })

  if (error) {
    console.error("❌ Error al subir:", error.message, error)
  } else {
    console.log("✅ Subida correcta:", data)
  }
}

// Ejecuta la subida
uploadFile(fileBuffer)
