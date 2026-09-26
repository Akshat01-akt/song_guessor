"use client";

import Link from "next/link";
import { useState } from "react";
import { Button } from "@/components/ui/button";
import { Field } from "@/components/ui/field";
import { errorText } from "@/lib/api";
import { authApi } from "@/lib/endpoints";
import { useAuth } from "@/providers/auth-provider";

export default function LoginPage() {
  const { signIn } = useAuth();
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    setError(null);
    setLoading(true);
    try {
      await signIn(await authApi.login(email.trim(), password));
    } catch (err) {
      setError(errorText(err));
      setLoading(false);
    }
  }

  return (
    <>
      <h1 className="font-display text-3xl text-fg">Welcome back</h1>
      <p className="mt-1.5 text-muted">Log in to keep your streak going.</p>
      <form onSubmit={submit} className="mt-8 space-y-4">
        <Field label="Email" name="email" type="email" autoComplete="email" required value={email} onChange={(e) => setEmail(e.target.value)} />
        <Field
          label="Password"
          name="password"
          type="password"
          autoComplete="current-password"
          required
          value={password}
          onChange={(e) => setPassword(e.target.value)}
        />
        <div className="flex justify-end">
          <Link href="/forgot-password" className="text-sm text-muted hover:text-primary">
            Forgot password?
          </Link>
        </div>
        {error ? <p className="text-sm text-danger">{error}</p> : null}
        <Button type="submit" full loading={loading}>
          Log in
        </Button>
      </form>
      <p className="mt-8 text-center text-sm text-muted">
        New here?{" "}
        <Link href="/register" className="font-medium text-primary hover:underline">
          Create an account
        </Link>
      </p>
    </>
  );
}
