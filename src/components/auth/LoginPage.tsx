import React, { useState } from 'react';
import { useApp } from '../../context/AppContext';
import {
  Package,
  User,
  Bike,
  Store,
  BarChart3,
  ArrowRight,
  ShieldCheck,
  Lock,
  Mail,
  CheckCircle2,
  Sparkles,
  Eye,
  EyeOff,
} from 'lucide-react';
import { UserRole } from '../../types/logistics';
import { api } from '../../services/api';

export const LoginPage: React.FC = () => {
  const { login, authError, isAuthLoading } = useApp();
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [name, setName] = useState('');
  const [verificationCode, setVerificationCode] = useState('');
  const [mode, setMode] = useState<'login' | 'register' | 'verify'>('login');
  const [formMessage, setFormMessage] = useState<string | null>(null);
  const [showPassword, setShowPassword] = useState(false);
  const [selectedRole, setSelectedRole] = useState<UserRole>('customer');

  const dashboards = [
    {
      role: 'customer' as UserRole,
      title: 'Customer Portal',
      subtitle: 'Track shipments, book parcels & manage private mailbox',
      badge: 'Ayobami Oketona',
      icon: User,
      color: 'text-sky-600',
      bgColor: 'bg-sky-50',
      borderColor: 'border-sky-200',
      buttonBg: 'bg-sky-600 hover:bg-sky-500 text-white',
    },
    {
      role: 'staff' as UserRole,
      title: 'Staff Operations Terminal',
      subtitle: 'Store counter intake, thermal barcode labels & 5:30 PM cutoff',
      badge: 'Counter Associate • Terminal #01',
      icon: Store,
      color: 'text-blue-600',
      bgColor: 'bg-blue-50',
      borderColor: 'border-blue-200',
      buttonBg: 'bg-blue-600 hover:bg-blue-500 text-white',
    },
    {
      role: 'rider' as UserRole,
      title: 'Rider / Driver Console',
      subtitle: 'Active delivery jobs, turn-by-turn map & QR confirmation',
      badge: 'Michael Driver • Courier Run',
      icon: Bike,
      color: 'text-amber-600',
      bgColor: 'bg-amber-50',
      borderColor: 'border-amber-200',
      buttonBg: 'bg-amber-600 hover:bg-amber-500 text-white',
    },
    {
      role: 'admin' as UserRole,
      title: 'Store Management & Admin',
      subtitle: 'Billed volume ($633.98), carrier analytics & mailbox revenue',
      badge: 'Executive Oversight',
      icon: BarChart3,
      color: 'text-indigo-600',
      bgColor: 'bg-indigo-50',
      borderColor: 'border-indigo-200',
      buttonBg: 'bg-indigo-600 hover:bg-indigo-500 text-white',
    },
  ];

  const handleCustomSignIn = (e: React.FormEvent) => {
    e.preventDefault();
    setFormMessage(null);
    void login(email, password).catch(() => undefined);
  };

  const handleRegister = async (e: React.FormEvent) => {
    e.preventDefault();
    setFormMessage(null);
    try {
      const result = await api.register(email, name, password);
      setFormMessage(result.message);
      setMode('verify');
    } catch (error) {
      setFormMessage(error instanceof Error ? error.message : 'Unable to create account');
    }
  };

  const handleVerify = async (e: React.FormEvent) => {
    e.preventDefault();
    setFormMessage(null);
    try {
      await api.verifyRegistration(email, verificationCode);
      window.location.reload();
    } catch (error) {
      setFormMessage(error instanceof Error ? error.message : 'Unable to verify account');
    }
  };

  return (
    <div
      className="relative w-full min-h-full bg-cover bg-center text-slate-800 p-5 flex flex-col justify-between overflow-y-auto no-scrollbar"
      style={{ backgroundImage: "url('/assets/login-warehouse.jpg')" }}
    >
      <div className="absolute inset-0 bg-white/45" aria-hidden="true" />
      <div className="relative z-10 flex min-h-full flex-col justify-between">
      {/* Brand Header */}
      <div className="pt-2 text-center">
        <div className="inline-flex items-center justify-center w-14 h-14 rounded-2xl bg-gradient-to-tr from-sky-500 to-blue-600 text-white shadow-lg shadow-sky-500/30 mb-3">
          <Package className="w-8 h-8" />
        </div>

        <h1 className="text-xl font-extrabold tracking-tight text-slate-900">
          JB & BEST LOGISTICS
        </h1>
        <div className="inline-flex items-center gap-1 mt-1 px-2.5 py-0.5 rounded-full bg-sky-50 border border-sky-200 text-sky-700 text-[11px] font-bold">
          <Sparkles className="w-3 h-3 text-sky-500" />
          <span>Shipping, Packing & Notary Made Simple</span>
        </div>
        <p className="text-xs text-slate-500 mt-2 max-w-xs mx-auto">
          Sign in or select a dashboard below to access your mobile portal.
        </p>
      </div>

      {/* 4 Dashboard Access Cards */}
      <div className="my-5 space-y-2.5">
        <div className="text-[11px] font-bold uppercase tracking-wider text-slate-400 px-1">
          Select Portal to Enter
        </div>

        {dashboards.map((dash) => {
          const Icon = dash.icon;
          return (
            <div
              key={dash.role}
              onClick={() => setSelectedRole(dash.role)}
              className={`p-3.5 rounded-2xl border transition-all cursor-pointer hover:shadow-md bg-white hover:border-sky-400 active:scale-[0.99] ${
                dash.borderColor
              }`}
            >
              <div className="flex items-start justify-between gap-3">
                <div className="flex items-start space-x-3">
                  <div className={`w-10 h-10 rounded-xl ${dash.bgColor} ${dash.color} flex items-center justify-center shrink-0 mt-0.5`}>
                    <Icon className="w-5 h-5" />
                  </div>
                  <div>
                    <div className="text-xs font-bold text-slate-900 flex items-center gap-1.5">
                      <span>{dash.title}</span>
                    </div>
                    <p className="text-[11px] text-slate-500 mt-0.5 leading-snug">
                      {dash.subtitle}
                    </p>
                    <div className="text-[10px] font-semibold text-slate-400 mt-1">
                      {dash.badge}
                    </div>
                  </div>
                </div>

                <div className={`p-2 rounded-xl ${dash.bgColor} ${dash.color} shrink-0`}>
                  <ArrowRight className="w-4 h-4" />
                </div>
              </div>
            </div>
          );
        })}
      </div>

      {/* Manual Sign In Form Accordion */}
      <div className="p-4 rounded-2xl bg-slate-50 border border-slate-200/80 mb-2">
        <div className="text-xs font-bold text-slate-800 mb-2.5 flex items-center justify-between">
          <span>Manual Account Sign In</span>
          <span className="text-[10px] text-slate-400 font-normal">All Roles Supported</span>
        </div>
        {authError && (
          <p className="mb-2.5 rounded-lg border border-red-200 bg-red-50 px-2.5 py-2 text-[11px] font-semibold text-red-600" role="alert">
            {authError}
          </p>
        )}

        <form
          onSubmit={
            mode === 'login'
              ? handleCustomSignIn
              : mode === 'register'
                ? handleRegister
                : handleVerify
          }
          className="space-y-2.5 text-xs"
        >
          {mode === 'register' && (
            <input
              type="text"
              value={name}
              onChange={(e) => setName(e.target.value)}
              placeholder="Full name"
              className="w-full px-3 py-2 rounded-xl border border-slate-200 bg-white text-slate-900 text-xs focus:border-sky-500 focus:outline-none"
            />
          )}
          <div>
            <div className="relative">
              <input
                type="email"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                placeholder="Email address"
                className="w-full pl-8 pr-3 py-2 rounded-xl border border-slate-200 bg-white text-slate-900 text-xs focus:border-sky-500 focus:outline-none"
              />
              <Mail className="w-3.5 h-3.5 text-slate-400 absolute left-2.5 top-2.5" />
            </div>
          </div>

          {mode !== 'verify' && <div>
            <div className="relative">
              <input
                type={showPassword ? 'text' : 'password'}
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                placeholder="Password"
                className="w-full pl-8 pr-9 py-2 rounded-xl border border-slate-200 bg-white text-slate-900 text-xs focus:border-sky-500 focus:outline-none"
              />
              <Lock className="w-3.5 h-3.5 text-slate-400 absolute left-2.5 top-2.5" />
              <button
                type="button"
                onClick={() => setShowPassword((visible) => !visible)}
                aria-label={showPassword ? 'Hide password' : 'Show password'}
                className="absolute right-2 top-1.5 p-1 text-slate-400 hover:text-sky-600"
              >
                {showPassword ? (
                  <EyeOff className="w-4 h-4" />
                ) : (
                  <Eye className="w-4 h-4" />
                )}
              </button>
            </div>
          </div>}
          {mode === 'verify' && (
            <input
              type="text"
              inputMode="numeric"
              value={verificationCode}
              onChange={(e) => setVerificationCode(e.target.value)}
              placeholder="6-digit verification code"
              maxLength={6}
              className="w-full px-3 py-2 rounded-xl border border-slate-200 bg-white text-slate-900 text-xs focus:border-sky-500 focus:outline-none"
            />
          )}
          {formMessage && (
            <p className="rounded-lg border border-sky-200 bg-sky-50 px-2.5 py-2 text-[11px] font-semibold text-sky-700">
              {formMessage}
            </p>
          )}

          <div className="flex items-center justify-between pt-1">
            {mode === 'login' && <select
              value={selectedRole}
              onChange={(e) => setSelectedRole(e.target.value as UserRole)}
              className="py-1 px-2 rounded-lg border border-slate-200 bg-white text-[11px] font-semibold text-slate-700"
            >
              <option value="customer">Customer Portal</option>
              <option value="staff">Staff Terminal</option>
              <option value="rider">Rider Console</option>
              <option value="admin">Store Admin</option>
            </select>}

            <button
              type="submit"
              disabled={isAuthLoading}
              className="py-1.5 px-4 rounded-xl bg-sky-600 hover:bg-sky-500 disabled:opacity-60 text-white font-bold text-xs shadow-sm shadow-sky-600/30 transition flex items-center gap-1"
            >
              <span>{mode === 'login' ? 'Sign In' : mode === 'register' ? 'Create Account' : 'Verify Account'}</span>
              <ArrowRight className="w-3.5 h-3.5" />
            </button>
          </div>
        </form>
        <button
          type="button"
          onClick={() => {
            setMode(mode === 'login' ? 'register' : 'login');
            setFormMessage(null);
          }}
          className="mt-2 text-[11px] font-bold text-sky-600 hover:text-sky-700"
        >
          {mode === 'login' ? 'Create a new customer account' : 'Back to sign in'}
        </button>
      </div>

        {/* Footer Info */}
        <div className="text-center text-[10px] text-slate-400 pt-2 border-t border-slate-100">
          <div>2450 Piedmont Rd NE, Atlanta, GA 30324</div>
          <div className="text-sky-600 font-semibold mt-0.5">Daily 5:30 PM Carrier Linehaul Cutoff</div>
        </div>
      </div>
    </div>
  );
};
