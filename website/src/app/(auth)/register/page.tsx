"use client";

import Link from "next/link";
import { useState } from "react";
import { Button } from "@/components/ui/button";
import { Field } from "@/components/ui/field";
import { errorText } from "@/lib/api";
import { authApi } from "@/lib/endpoints";
import { useAuth } from "@/providers/auth-provider";

export default function RegisterPage() {
  const { signIn } = useAuth();
  const [form, setForm] = useState({ username: "", email: "", password: "" });
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);

  const set = (key: keyof typeof form) => (e: React.ChangeEvent<HTMLInputElement>) =>
    setForm((f) => ({ ...f, [key]: e.target.value }));

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    setError(null);
    // Same limits as backend UserCreate.
    if (form.username.trim().length < 3) return setError("Username must be at least 3 characters.");
    if (form.password.length < 8) return setError("Password must be at least 8 characters.");
    setLoading(true);
    try {
      await signIn(await authApi.register(form.username.trim(), form.email.trim(), form.password));
    } catch (err) {
      setError(errorText(err));
      setLoading(false);
    }
  }

  return (
    <>
      <h1 className="font-display text-3xl text-fg">Create your account</h1>
      <p className="mt-1.5 text-muted">One account for the app and the web.</p>
      <form onSubmit={submit} className="mt-8 space-y-4">
        <Field label="Username" name="username" autoComplete="username" required maxLength={32} value={form.username} onChange={set("username")} />
        <Field label="Email" name="email" type="email" autoComplete="email" required value={form.email} onChange={set("email")} />
        <Field
          label="Password"
          name="password"
          type="password"
          autoComplete="new-password"
          required
          placeholder="At least 8 characters"
          value={form.password}
          onChange={set("password")}
        />
        {error ? <p className="text-sm text-danger">{error}</p> : null}
        <Button type="submit" full loading={loading}>
          Create account
        </Button>
      </form>
      <p className="mt-8 text-center text-sm text-muted">
        Already playing?{" "}
        <Link href="/login" className="font-medium text-primary hover:underline">
          Log in
        </Link>
      </p>
    </>
  );
}
