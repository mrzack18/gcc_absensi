import { motion } from 'framer-motion';
import { type LucideIcon } from 'lucide-react';
import { Card, CardContent } from '@/components/ui/card';
import { cn } from '@/lib/utils';

export type StatTone = 'blue' | 'green' | 'amber' | 'red' | 'sky' | 'teal' | 'slate' | 'emerald' | 'violet';

const TONE_CLASS: Record<StatTone, string> = {
  blue: 'bg-blue-100 text-blue-600',
  green: 'bg-green-100 text-green-600',
  amber: 'bg-amber-100 text-amber-600',
  red: 'bg-red-100 text-red-600',
  sky: 'bg-sky-100 text-sky-600',
  teal: 'bg-teal-100 text-teal-600',
  slate: 'bg-slate-100 text-slate-600',
  emerald: 'bg-emerald-100 text-emerald-600',
  violet: 'bg-violet-100 text-violet-600',
};

interface StatCardProps {
  title: string;
  value: number | string;
  icon: LucideIcon;
  tone?: StatTone;
  subtitle?: string;
  index?: number;
}

export function StatCard({ title, value, icon: Icon, tone = 'blue', subtitle, index = 0 }: StatCardProps) {
  return (
    <motion.div
      initial={{ opacity: 0, y: 16, scale: 0.97 }}
      animate={{ opacity: 1, y: 0, scale: 1 }}
      transition={{ duration: 0.35, delay: index * 0.06, ease: 'easeOut' }}
    >
      <Card className="h-full overflow-hidden">
        <CardContent className="flex h-full flex-row items-center gap-3 p-3 sm:gap-3.5 sm:p-4">
          <div className={cn('flex h-9 w-9 shrink-0 items-center justify-center rounded-xl sm:h-10 sm:w-10', TONE_CLASS[tone])}>
            <Icon className="h-4 w-4 sm:h-5 sm:w-5" />
          </div>
          <div className="min-w-0 flex-1">
            <p className="truncate text-xs font-medium leading-snug text-muted-foreground">{title}</p>
            <p className="text-lg font-bold tabular-nums leading-tight sm:text-xl">{value}</p>
            {subtitle && <p className="truncate text-xs text-muted-foreground">{subtitle}</p>}
          </div>
        </CardContent>
      </Card>
    </motion.div>
  );
}
