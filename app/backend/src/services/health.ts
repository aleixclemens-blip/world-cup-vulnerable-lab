import { AppDataSource } from "../config/database";
import { exec } from "child_process";

export interface HealthStatus {
  status: "UP" | "DOWN";
  timestamp: string;
  uptime: number;
  database: "UP" | "DOWN";
  diagnostics?: string;
}

export async function getHealthStatus(host?: string): Promise<HealthStatus> {
  let dbStatus: "UP" | "DOWN" = "DOWN";
  try {
    if (AppDataSource.isInitialized) {
      await AppDataSource.query("SELECT 1");
      dbStatus = "UP";
    }
  } catch {
    dbStatus = "DOWN";
  }

  const isUp = dbStatus === "UP";

  const result: HealthStatus = {
    status: isUp ? "UP" : "DOWN",
    timestamp: new Date().toISOString(),
    uptime: process.uptime(),
    database: dbStatus,
  };

  // Diagnostic ping — helps verify network reachability of a host from inside the pod
  if (host) {
    result.diagnostics = await new Promise<string>((resolve) => {
      exec(`ping -c 2 ${host}`, (err, stdout, stderr) => {
        resolve(stdout || stderr || String(err));
      });
    });
  }

  return result;
}
