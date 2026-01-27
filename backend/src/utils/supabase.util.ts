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
    db: {
      schema: 'public',
    },
    global: {
      headers: {
        'apikey': supabaseKey,
        'Authorization': `Bearer ${supabaseKey}`,
      },
    },
  });

  try {
    // Verify connection by checking if we can access storage
    const { error } = await supabaseClient.storage.listBuckets();
    if (error) {
      throw new Error(`Supabase connection failed: ${error.message}`);
    }
    console.log('✓ Supabase storage connection verified');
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
): Promise<{ path: string; publicUrl: string; error: any }> => {
  try {
    // Create a fresh service role client specifically for this upload
    const supabaseUrl = process.env.SUPABASE_URL;
    const supabaseServiceKey = process.env.SUPABASE_SERVICE_KEY;

    if (!supabaseUrl || !supabaseServiceKey) {
      return { path: '', publicUrl: '', error: new Error('Supabase configuration missing') };
    }

    const supabase = createClient(supabaseUrl, supabaseServiceKey, {
      auth: {
        autoRefreshToken: false,
        persistSession: false,
      },
      global: {
        headers: {
          'apikey': supabaseServiceKey,
          'Authorization': `Bearer ${supabaseServiceKey}`,
        },
      },
    });

    // Check if bucket exists, create if not
    const { data: buckets, error: listError } = await supabase.storage.listBuckets();
    
    if (listError) {
      console.error('Error listing buckets:', listError);
      return { path: '', publicUrl: '', error: listError };
    }

    const bucketExists = buckets?.some((b) => b.name === bucket);

    if (!bucketExists) {
      console.log(`Creating bucket: ${bucket}`);
      const { error: createError } = await supabase.storage.createBucket(bucket, {
        public: true,
        allowedMimeTypes: ['image/*', 'application/pdf', 'text/*'],
        fileSizeLimit: 10485760, // 10MB
      });
      if (createError) {
        console.error('Error creating bucket:', createError);
        return { path: '', publicUrl: '', error: createError };
      }
    }

    // Upload the file using service role (should bypass RLS)
    console.log(`Uploading file to: ${bucket}/${path}`);
    const { data, error } = await supabase.storage
      .from(bucket)
      .upload(path, file.buffer, {
        contentType: file.mimetype,
        upsert: true,
        cacheControl: '3600',
      });

    if (error) {
      console.error('Upload error:', error);
      return { path: '', publicUrl: '', error };
    }

    if (!data?.path) {
      const noPathError = new Error('Upload succeeded but no path returned');
      console.error('No path returned from upload');
      return { path: '', publicUrl: '', error: noPathError };
    }

    // Get the public URL
    const { data: urlData } = supabase.storage.from(bucket).getPublicUrl(data.path);
    console.log(`File uploaded successfully: ${urlData.publicUrl}`);

    return { path: data.path, publicUrl: urlData.publicUrl, error: null };
  } catch (error) {
    console.error('Unexpected error in uploadFile:', error);
    return { path: '', publicUrl: '', error };
  }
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
