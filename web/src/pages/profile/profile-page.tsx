import { useEffect, useState, type FormEvent } from 'react';
import { motion } from 'framer-motion';
import { KeyRound, Loader2, Save, UserRound } from 'lucide-react';
import { useAuth } from '@/context/auth-context';
import { useProfile, useUpdatePassword, useUpdateProfile } from '@/hooks/use-auth';
import { getErrorMessage } from '@/config/api';
import { Avatar, AvatarFallback } from '@/components/ui/avatar';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Skeleton } from '@/components/ui/skeleton';
import { initials } from '@/lib/format';

export function ProfilePage() {
  const { refresh } = useAuth();
  const profileQuery = useProfile();
  const updateProfile = useUpdateProfile();
  const updatePassword = useUpdatePassword();

  const [name, setName] = useState('');
  const [email, setEmail] = useState('');
  const [phone, setPhone] = useState('');
  const [profileMsg, setProfileMsg] = useState<{ type: 'ok' | 'err'; text: string } | null>(null);

  const [oldPassword, setOldPassword] = useState('');
  const [newPassword, setNewPassword] = useState('');
  const [confirmPassword, setConfirmPassword] = useState('');
  const [passwordMsg, setPasswordMsg] = useState<{ type: 'ok' | 'err'; text: string } | null>(null);

  const profile = profileQuery.data;

  useEffect(() => {
    if (profile) {
      setName(profile.name ?? '');
      setEmail(profile.email ?? '');
      setPhone(profile.phone ?? '');
    }
  }, [profile]);

  const handleSaveProfile = async (e: FormEvent) => {
    e.preventDefault();
    setProfileMsg(null);
    if (name.trim().length < 2) {
      setProfileMsg({ type: 'err', text: 'Nama minimal 2 karakter.' });
      return;
    }
    if (!email.includes('@')) {
      setProfileMsg({ type: 'err', text: 'Email tidak valid.' });
      return;
    }
    try {
      await updateProfile.mutateAsync({
        name: name.trim(),
        email: email.trim(),
        phone: phone.trim() || null,
      });
      await refresh();
      setProfileMsg({ type: 'ok', text: 'Profil berhasil disimpan.' });
    } catch (err) {
      setProfileMsg({ type: 'err', text: getErrorMessage(err, 'Gagal menyimpan profil') });
    }
  };

  const handleChangePassword = async (e: FormEvent) => {
    e.preventDefault();
    setPasswordMsg(null);
    if (newPassword.length < 6) {
      setPasswordMsg({ type: 'err', text: 'Password baru minimal 6 karakter.' });
      return;
    }
    if (newPassword !== confirmPassword) {
      setPasswordMsg({ type: 'err', text: 'Konfirmasi password tidak cocok.' });
      return;
    }
    try {
      await updatePassword.mutateAsync({ old_password: oldPassword, new_password: newPassword });
      setOldPassword('');
      setNewPassword('');
      setConfirmPassword('');
      setPasswordMsg({ type: 'ok', text: 'Password berhasil diubah.' });
    } catch (err) {
      setPasswordMsg({ type: 'err', text: getErrorMessage(err, 'Gagal mengubah password') });
    }
  };

  return (
    <div className="mx-auto w-full min-w-0 max-w-2xl space-y-4 lg:max-w-3xl">
      {/* Header profil */}
      <motion.div initial={{ opacity: 0, y: -8 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.3 }}>
        <Card className="overflow-hidden">
          <div className="bg-gradient-to-r from-[#2563EB] to-[#1D4ED8] p-4 text-white sm:p-6">
            {profileQuery.isLoading || !profile ? (
              <div className="flex items-center gap-3 sm:gap-4">
                <Skeleton className="h-14 w-14 shrink-0 rounded-full bg-white/20 sm:h-16 sm:w-16" />
                <div className="min-w-0 flex-1 space-y-2">
                  <Skeleton className="h-5 w-40 max-w-full bg-white/20" />
                  <Skeleton className="h-4 w-28 max-w-full bg-white/20" />
                </div>
              </div>
            ) : (
              <div className="flex items-center gap-3 sm:gap-4">
                <Avatar className="h-14 w-14 shrink-0 sm:h-16 sm:w-16">
                  <AvatarFallback className="bg-white/20 text-lg font-bold text-white sm:text-xl">
                    {initials(profile.name)}
                  </AvatarFallback>
                </Avatar>
                <div className="min-w-0 flex-1">
                  <h1 className="truncate text-base font-bold sm:text-xl">{profile.name}</h1>
                  <p className="truncate text-xs text-white/85 sm:text-sm">{profile.email}</p>
                  <Badge className="mt-1.5 shrink-0 bg-white/20 text-white hover:bg-white/25">Owner</Badge>
                </div>
              </div>
            )}
          </div>
        </Card>
      </motion.div>

      {/* Informasi profil */}
      <motion.div initial={{ opacity: 0, y: 12 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.3, delay: 0.06 }}>
        <Card>
          <CardHeader>
            <CardTitle className="flex items-center gap-2 text-base">
              <UserRound className="h-4 w-4 text-primary" />
              Informasi Profil
            </CardTitle>
            <CardDescription>Ubah data diri Anda di bawah ini.</CardDescription>
          </CardHeader>
          <CardContent>
            {profileMsg && (
              <div
                className={`mb-4 rounded-lg border px-3 py-2.5 text-sm ${
                  profileMsg.type === 'ok'
                    ? 'border-green-200 bg-green-50 text-green-800'
                    : 'border-red-200 bg-red-50 text-red-700'
                }`}
              >
                {profileMsg.text}
              </div>
            )}
            <form onSubmit={handleSaveProfile} className="space-y-4">
              <div className="grid gap-4 sm:grid-cols-2">
                <div className="space-y-2">
                  <Label htmlFor="profile-name">Nama</Label>
                  <Input
                    id="profile-name"
                    value={name}
                    onChange={(e) => setName(e.target.value)}
                    placeholder="Nama lengkap"
                    maxLength={191}
                    required
                  />
                </div>
                <div className="space-y-2">
                  <Label htmlFor="profile-email">Email</Label>
                  <Input
                    id="profile-email"
                    type="email"
                    value={email}
                    onChange={(e) => setEmail(e.target.value)}
                    placeholder="nama@email.com"
                    maxLength={191}
                    required
                  />
                </div>
              </div>
              <div className="space-y-2">
                <Label htmlFor="profile-phone">Nomor Telepon</Label>
                <Input
                  id="profile-phone"
                  value={phone}
                  onChange={(e) => setPhone(e.target.value)}
                  placeholder="08xx..."
                  maxLength={32}
                />
              </div>
              <div className="flex flex-col-reverse gap-2 sm:flex-row sm:justify-end">
                <Button type="submit" disabled={updateProfile.isPending} className="w-full sm:w-auto">
                  {updateProfile.isPending && <Loader2 className="h-4 w-4 animate-spin" />}
                  <Save className="h-4 w-4" />
                  Simpan Perubahan
                </Button>
              </div>
            </form>
          </CardContent>
        </Card>
      </motion.div>

      {/* Ubah password */}
      <motion.div initial={{ opacity: 0, y: 12 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.3, delay: 0.12 }}>
        <Card>
          <CardHeader>
            <CardTitle className="flex items-center gap-2 text-base">
              <KeyRound className="h-4 w-4 text-primary" />
              Ubah Password
            </CardTitle>
            <CardDescription>Gunakan password minimal 6 karakter.</CardDescription>
          </CardHeader>
          <CardContent>
            {passwordMsg && (
              <div
                className={`mb-4 rounded-lg border px-3 py-2.5 text-sm ${
                  passwordMsg.type === 'ok'
                    ? 'border-green-200 bg-green-50 text-green-800'
                    : 'border-red-200 bg-red-50 text-red-700'
                }`}
              >
                {passwordMsg.text}
              </div>
            )}
            <form onSubmit={handleChangePassword} className="space-y-4">
              <div className="space-y-2">
                <Label htmlFor="pw-old">Password Lama</Label>
                <Input
                  id="pw-old"
                  type="password"
                  value={oldPassword}
                  onChange={(e) => setOldPassword(e.target.value)}
                  autoComplete="current-password"
                  required
                />
              </div>
              <div className="grid gap-4 sm:grid-cols-2">
                <div className="space-y-2">
                  <Label htmlFor="pw-new">Password Baru</Label>
                  <Input
                    id="pw-new"
                    type="password"
                    value={newPassword}
                    onChange={(e) => setNewPassword(e.target.value)}
                    autoComplete="new-password"
                    required
                  />
                </div>
                <div className="space-y-2">
                  <Label htmlFor="pw-confirm">Konfirmasi Password Baru</Label>
                  <Input
                    id="pw-confirm"
                    type="password"
                    value={confirmPassword}
                    onChange={(e) => setConfirmPassword(e.target.value)}
                    autoComplete="new-password"
                    required
                  />
                </div>
              </div>
              <div className="flex flex-col-reverse gap-2 sm:flex-row sm:justify-end">
                <Button type="submit" disabled={updatePassword.isPending} className="w-full sm:w-auto">
                  {updatePassword.isPending && <Loader2 className="h-4 w-4 animate-spin" />}
                  <KeyRound className="h-4 w-4" />
                  Ubah Password
                </Button>
              </div>
            </form>
          </CardContent>
        </Card>
      </motion.div>
    </div>
  );
}
