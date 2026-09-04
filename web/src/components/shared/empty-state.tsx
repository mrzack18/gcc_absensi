import { motion } from 'framer-motion';
import { Inbox, type LucideIcon } from 'lucide-react';

interface EmptyStateProps {
  icon?: LucideIcon;
  title?: string;
  description?: string;
}

export function EmptyState({
  icon: Icon = Inbox,
  title = 'Tidak ada data',
  description = 'Coba ubah filter atau tambah data baru.',
}: EmptyStateProps) {
  return (
    <motion.div
      initial={{ opacity: 0, scale: 0.97 }}
      animate={{ opacity: 1, scale: 1 }}
      className="flex flex-col items-center justify-center gap-2 px-4 py-10 text-center sm:py-12"
    >
      <div className="flex h-12 w-12 items-center justify-center rounded-full bg-muted">
        <Icon className="h-6 w-6 text-muted-foreground" />
      </div>
      <p className="text-sm font-semibold sm:text-base">{title}</p>
      <p className="max-w-sm text-xs text-muted-foreground sm:text-sm">{description}</p>
    </motion.div>
  );
}
