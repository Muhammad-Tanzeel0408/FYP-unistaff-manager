import { createClient, SupabaseClient } from '@supabase/supabase-js';

let supabaseClient: SupabaseClient | null = null;

/**
 * Initializes the Supabase client and verifies the connection to Supabase Storage.
 * This function should be called once at application startup.
 * @throws Error if Supabase URL or Service Key are not provided, or if the connection fails.
 */
export const initializeSupabase = async (): Promise<void> => {
  const supabaseUrl = process.env.SUPABASE_URL;
  const supabaseKey = process.env.SUPABASE_SERVICE_KEY;

  if (!supabaseUrl || !supabaseKey) {
    throw new Error(
      'Supabase URL and Service Key must be provided in environment variables',
    );
  }

  supabaseClient = createClient(supabaseUrl, supabaseKey, {
    auth: {
      autoRefreshToken: false,
      persistSession: false,
    },
  });

  try {
    // Verify connection by checking if we can access storage
    const { error } = await supabaseClient.storage.listBuckets();
    if (error) {
      throw new Error(`Supabase connection failed: ${error.message}`);
    }
  } catch (error: any) {
    throw new Error(
      `Failed to verify Supabase connection: ${error.message || error}`,
    );
  }
};

/**
 * Get the initialized Supabase client.
 * @throws Error if Supabase client has not been initialized
 */
export const getSupabaseClient = (): SupabaseClient => {
  if (!supabaseClient) {
    throw new Error(
      'Supabase client not initialized. Call initializeSupabase() first.',
    );
  }
  return supabaseClient;
};

/**
 * Get a Supabase client for a specific user (for auth operations)
 */
export const getSupabaseAuthClient = (accessToken?: string): SupabaseClient => {
  const supabaseUrl = process.env.SUPABASE_URL;
  const supabaseKey = process.env.SUPABASE_SERVICE_KEY;

  if (!supabaseUrl || !supabaseKey) {
    throw new Error('Supabase URL and Service Key must be provided');
  }

  if (accessToken) {
    return createClient(supabaseUrl, supabaseKey, {
      global: {
        headers: {
          Authorization: `Bearer ${accessToken}`,
        },
      },
      auth: {
        autoRefreshToken: false,
        persistSession: false,
      },
    });
  }
  return getSupabaseClient();
};

export const uploadFile = async (
  bucket: string,
  path: string,
  file: Express.Multer.File,
): Promise<{ path: string; error: any }> => {
  const supabase = getSupabaseClient();
  const { data, error } = await supabase.storage
    .from(bucket)
    .upload(path, file.buffer, {
      contentType: file.mimetype,
      upsert: true,
    });

  return { path: data?.path || '', error };
};

export const getSignedUrl = async (
  bucket: string,
  path: string,
  expiresIn: number = 3600,
): Promise<{ url: string; error: any }> => {
  const supabase = getSupabaseClient();
  const { data, error } = await supabase.storage
    .from(bucket)
    .createSignedUrl(path, expiresIn);

  return { url: data?.signedUrl || '', error };
};

export const deleteFile = async (
  bucket: string,
  path: string,
): Promise<{ error: any }> => {
  const supabase = getSupabaseClient();
  const { error } = await supabase.storage.from(bucket).remove([path]);
  return { error };
};
