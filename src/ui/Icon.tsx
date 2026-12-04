// Semantic icon names. Screens ask for "heat" or "moon", never for a glyph, so
// a native build maps each name once (SF Symbols / Material Symbols) and no
// screen has to change.

import {
  Ban, Baby, BedDouble, Bandage, Bell, BookOpen, Check, CircleCheck, CircleDashed, ChevronDown,
  ChevronLeft, ChevronRight, Clock, CloudSun, Coffee, Download, Droplet, ExternalLink, Eye,
  Flame, Footprints, Gift, HandHeart, Heart, Info, Lock, MapPin, MessageCircle, Moon,
  NotebookPen, Pause, Pencil, Pill, Plus, Search, Settings, ShieldCheck, Sparkles, Stethoscope,
  Sun, SunMoon, Thermometer, Trash2, TrendingUp, TriangleAlert, Upload, Utensils, Wind, X,
  CalendarDays, CalendarPlus, Smartphone, Waves, Leaf,
} from "lucide-react";

const MAP = {
  today: Sun,
  calendar: CalendarDays,
  insights: TrendingUp,
  settings: Settings,
  plus: Plus,
  back: ChevronLeft,
  next: ChevronRight,
  down: ChevronDown,
  close: X,
  check: Check,
  known: CircleCheck,
  assumed: CircleDashed,
  moon: Moon,
  drop: Droplet,
  heart: Heart,
  bell: Bell,
  heat: Thermometer,
  air: Wind,
  book: BookOpen,
  lock: Lock,
  shield: ShieldCheck,
  pin: MapPin,
  appearance: SunMoon,
  notes: NotebookPen,
  clock: Clock,
  info: Info,
  trash: Trash2,
  edit: Pencil,
  food: Utensils,
  walk: Footprints,
  gift: Gift,
  rest: BedDouble,
  warm: Flame,
  download: Download,
  upload: Upload,
  external: ExternalLink,
  warning: TriangleAlert,
  eye: Eye,
  spark: Sparkles,
  avoid: Ban,
  message: MessageCircle,
  pill: Pill,
  baby: Baby,
  pause: Pause,
  weather: CloudSun,
  care: HandHeart,
  bandage: Bandage,
  doctor: Stethoscope,
  cup: Coffee,
  search: Search,
  addDay: CalendarPlus,
  phone: Smartphone,
  humid: Waves,
  leaf: Leaf,
} as const;

export type IconName = keyof typeof MAP;

export function Icon({
  name,
  size = 22,
  stroke = 1.75,
  className,
}: {
  name: IconName;
  size?: number;
  stroke?: number;
  className?: string;
}) {
  const C = MAP[name];
  return <C size={size} strokeWidth={stroke} className={className} aria-hidden />;
}
