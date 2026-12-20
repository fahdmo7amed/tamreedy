import { createClient } from '@supabase/supabase-js';

// المفتاح العام بس. مفتاح service_role عمره ما يدخل المتصفح.
export const supabase = createClient(
  'https://bsmtghpzfmhrpzfvnugn.supabase.co',
  'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJzbXRnaHB6Zm1ocnB6ZnZudWduIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTc3Nzk2MjUsImV4cCI6MjExMzM1NTYyNX0.hchf2U3IJh1YsghXk7WOfsQPVIONxXo4o4hcC1Wx8Sg',
);
