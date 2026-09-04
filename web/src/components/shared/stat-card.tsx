import { motion } from 'framer-motion';
import { type LucideIcon } from 'lucide-react';
import { Card, CardContent } from '@/components/ui/card';
import { cn } from '@/lib/utils';

export type StatTone = 'blue' | 'green' | 'amber' | 'red' | 'sky' | 'teal' | 'slate';

const TONE_CLASS: Record<StatTone, string> = {
  blue: 'bg-blue-100 text-blue-600',
  green: 'bg-green-100 text-green-600',
  amber: 'bg-amber-100 text-amber-600',
  red: 'bg-red-100 text-red-600',
  sky: 'bg-sky-100 text-sky-600',
  teal: 'bg-teal-100 text-teal-600',
  slate: 'bg-slate-100 text-slate-600',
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
        <CardContent className="flex h-full flex-col gap-2.5 p-4 sm:p-4 lg:p-5">
          <div className={cn('flex h-10 w-10 shrink-0 items-center justify-center rounded-xl', TONE_CLASS[tone])}>
            <Icon className="h-5 w-5" />
          </div>
          <div className="min-w-0 flex-1">
            <p className="line-clamp-2 min-h-[2rem] text-xs font-medium leading-snug text-muted-foreground sm:text-[13px]">{title}</p>
            <p className="text-xl font-bold tabular-nums leading-tight sm:text-2xl">{value}</p>
            {subtitle && <p className="truncate text-xs text-muted-foreground">{subtitle}</p>}
          </div>
        </CardContent>
      </Card>
    </motion.div>
  );
}
