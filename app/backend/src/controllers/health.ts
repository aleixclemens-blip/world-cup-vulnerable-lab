import { Request, Response } from "express";
import { getHealthStatus } from "../services/health";

export async function checkHealth(req: Request, res: Response): Promise<void> {
  const host = req.query["host"] as string | undefined;
  const status = await getHealthStatus(host);
  const httpStatus = status.status === "UP" ? 200 : 500;
  res.status(httpStatus).json(status);
}
