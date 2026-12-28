import type { Job, JobState } from "./types.js";

const jobs = new Map<string, Job>();

export function addJob(job: Job): void {
  jobs.set(job.id, job);
}

export function getJob(id: string): Job | undefined {
  return jobs.get(id);
}

export function setState(id: string, state: JobState): boolean {
  const job = jobs.get(id);
  if (!job) return false;
  job.state = state;
  return true;
}

export function reassign(id: string, owner: string): boolean {
  const job = jobs.get(id);
  if (!job) return false;
  job.owner = owner;
  return true;
}

export function reset(): void {
  jobs.clear();
}
