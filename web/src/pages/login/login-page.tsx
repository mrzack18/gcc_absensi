import { useState, type FormEvent } from 'react';
import { useNavigate } from 'react-router-dom';
import { motion } from 'framer-motion';
import { ArrowRight, Eye, EyeOff, Loader2, Lock, Mail } from 'lucide-react';
import { useAuth } from '@/context/auth-context';
import { getErrorMessage } from '@/config/api';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';

export function LoginPage() {
  const { login, loggingIn } = useAuth();
  const navigate = useNavigate();
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [shakeKey, setShakeKey] = useState(0);

  const handleSubmit = async (e: FormEvent) => {
    e.preventDefault();
    setError(null);
    try {
      await login(email.trim(), password);
      navigate('/', { replace: true });
    } catch (err) {
      setError(getErrorMessage(err, 'Email atau password salah'));
      setShakeKey((k) => k + 1);
    }
  };

  return (
    <div className="relative flex min-h-screen min-w-0 items-center justify-center overflow-hidden bg-gradient-to-br from-[#1E40AF] via-[#2563EB] to-[#0EA5E9] p-4 sm:p-6">
      {/* Lingkaran dekoratif */}
      <motion.div
        className="pointer-events-none absolute -left-16 -top-16 h-52 w-52 rounded-full bg-white/10 sm:-left-24 sm:-top-24 sm:h-72 sm:w-72"
        animate={{ y: [0, 20, 0], x: [0, 12, 0] }}
        transition={{ duration: 8, repeat: Infinity, ease: 'easeInOut' }}
      />
      <motion.div
        className="pointer-events-none absolute -bottom-20 -right-12 h-64 w-64 rounded-full bg-white/10 sm:-bottom-32 sm:-right-20 sm:h-96 sm:w-96"
        animate={{ y: [0, -24, 0], x: [0, -12, 0] }}
        transition={{ duration: 10, repeat: Infinity, ease: 'easeInOut' }}
      />
      <motion.div
        className="pointer-events-none absolute right-[8%] top-[10%] hidden h-24 w-24 rounded-full border-[10px] border-white/15 sm:block lg:right-[12%] lg:top-[14%]"
        animate={{ rotate: 360 }}
        transition={{ duration: 24, repeat: Infinity, ease: 'linear' }}
      />

      <div className="relative z-10 w-full min-w-0 max-w-md">
        {/* Logo + judul */}
        <motion.div
          initial={{ opacity: 0, y: -20 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.5 }}
          className="mb-6 flex flex-col items-center text-center"
        >
          <motion.div
            initial={{ scale: 0.6, opacity: 0 }}
            animate={{ scale: 1, opacity: 1 }}
            transition={{ duration: 0.5, delay: 0.1 }}
            className="mb-4 rounded-2xl bg-white p-3 shadow-xl"
          >
            <img src="/gcc_logo.png" alt="GCC" className="h-14 w-14 object-contain sm:h-16 sm:w-16" />
          </motion.div>
          <h1 className="text-xl font-extrabold tracking-tight text-white sm:text-2xl">GCC Absensi</h1>
          <p className="mt-1 max-w-full truncate rounded-full bg-white/20 px-3 py-1 text-xs font-medium text-white">
            Panel Owner — Sistem Absensi Pegawai
          </p>
        </motion.div>

        {/* Kartu form */}
        <motion.div
          key={shakeKey}
          initial={{ opacity: 0, y: 24 }}
          animate={{ opacity: 1, y: 0, x: shakeKey > 0 ? [0, -10, 10, -6, 6, 0] : 0 }}
          transition={{ duration: 0.45 }}
          className="rounded-3xl bg-white p-5 shadow-2xl sm:p-8"
        >
          <h2 className="text-base font-bold sm:text-lg">Selamat Datang</h2>
          <p className="mb-5 text-xs text-muted-foreground sm:text-sm">Masuk untuk melanjutkan</p>

          {error && (
            <motion.div
              initial={{ opacity: 0, height: 0 }}
              animate={{ opacity: 1, height: 'auto' }}
              className="mb-4 overflow-hidden rounded-lg border border-red-200 bg-red-50 px-3 py-2.5 text-sm text-red-700"
            >
              {error}
            </motion.div>
          )}

          <form onSubmit={handleSubmit} className="space-y-4">
            <div className="space-y-2">
              <Label htmlFor="email">Email</Label>
              <div className="relative">
                <Mail className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-muted-foreground" />
                <Input
                  id="email"
                  type="email"
                  placeholder="owner@gcc.com"
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  className="pl-9"
                  autoComplete="email"
                  required
                />
              </div>
            </div>

            <div className="space-y-2">
              <Label htmlFor="password">Password</Label>
              <div className="relative">
                <Lock className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-muted-foreground" />
                <Input
                  id="password"
                  type={showPassword ? 'text' : 'password'}
                  placeholder="••••••••"
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  className="pl-9 pr-10"
                  autoComplete="current-password"
                  required
                />
                <button
                  type="button"
                  onClick={() => setShowPassword((v) => !v)}
                  className="absolute right-3 top-1/2 -translate-y-1/2 text-muted-foreground hover:text-foreground"
                  aria-label={showPassword ? 'Sembunyikan password' : 'Tampilkan password'}
                >
                  {showPassword ? <EyeOff className="h-4 w-4" /> : <Eye className="h-4 w-4" />}
                </button>
              </div>
            </div>

            <Button
              type="submit"
              disabled={loggingIn}
              className="w-full bg-gradient-to-r from-[#2563EB] to-[#1D4ED8] font-semibold shadow-lg"
            >
              {loggingIn ? (
                <>
                  <Loader2 className="h-4 w-4 animate-spin" />
                  Memeriksa...
                </>
              ) : (
                <>
                  Masuk
                  <ArrowRight className="h-4 w-4" />
                </>
              )}
            </Button>
          </form>

          <p className="mt-5 text-center text-xs text-muted-foreground">
            Lupa password? Hubungi administrator.
          </p>
        </motion.div>

        <p className="mt-4 text-center text-xs text-white/70">GCC Absensi v0.1 — Khusus Role Owner</p>
      </div>
    </div>
  );
}
