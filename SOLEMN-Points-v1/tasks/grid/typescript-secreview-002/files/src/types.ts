export type JobState = "pending" | "flying" | "complete" | "failed";

export interface Job {
  id: string;
  site: string;
  state: JobState;
  owner: string;
}

export type Command =
  | { kind: "start"; jobId: string }
  | { kind: "complete"; jobId: string; acres: number }
  | { kind: "export"; jobId: string; outPath: string }
  | { kind: "reassign"; jobId: string; newOwner: string };
