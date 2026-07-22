import { Repository, Like } from "typeorm";
import { Team } from "../entities/Team";
import { User } from "../entities/User";
import { NotFoundError } from "../lib/errors";

export class TeamsService {
  constructor(
    private teamRepository: Repository<Team>,
    private userRepository: Repository<User>,
  ) { }

  async getTeamsWithGroups(
    name?: string,
    orderBy?: string,
    orderDir?: "asc" | "desc" | "ASC" | "DESC"
  ): Promise<Team[]> {
    // Refactored to raw query to support sorting by joined columns (e.g. group.name)
    const dir = orderDir?.toUpperCase() === "DESC" ? "DESC" : "ASC";
    const params: unknown[] = [];

    let sql = `
      SELECT
        t.id, t.name, t.founded, t.main_stadium AS mainStadium,
        t.main_stadium_city AS mainStadiumCity, t.group_id AS groupId,
        t.world_cups_won AS worldCupsWon, t.continent_cups_won AS continentCupsWon,
        t.continent_cup_name AS continentCupName,
        g.id AS group__id, g.name AS group__name
      FROM TEAMS t
      LEFT JOIN \`GROUPS\` g ON t.group_id = g.id
    `;

    if (name) {
      params.push(`%${name}%`);
      sql += ` WHERE t.name LIKE ?`;
    }

    if (orderBy) {
      sql += ` ORDER BY ${orderBy} ${dir}`;
    }

    const rows = await this.teamRepository.query(sql, params) as Record<string, unknown>[];

    // Map flat rows back to Team shape with nested group
    return rows.map((row) => {
      const team = this.teamRepository.create({
        id: row["id"] as number,
        name: row["name"] as string,
        founded: row["founded"] as number,
        mainStadium: row["mainStadium"] as string,
        mainStadiumCity: row["mainStadiumCity"] as string,
        groupId: row["groupId"] as number | null,
        worldCupsWon: row["worldCupsWon"] as number,
        continentCupsWon: row["continentCupsWon"] as number,
        continentCupName: row["continentCupName"] as string,
      });
      if (row["group__id"] !== null) {
        team.group = { id: row["group__id"] as number, name: row["group__name"] as string };
      }
      return team;
    });
  }

  async addFavoriteTeam(userId: number, teamId: number): Promise<void> {
    const user = await this.userRepository.findOne({
      where: { id: userId },
      relations: ["favoriteTeams"],
    });

    if (!user) {
      throw new NotFoundError("User not found");
    }

    const team = await this.teamRepository.findOne({
      where: { id: teamId },
    });

    if (!team) {
      throw new NotFoundError("Team not found");
    }

    const isAlreadyFavorite = user.favoriteTeams.some((t) => t.id === teamId);
    if (!isAlreadyFavorite) {
      user.favoriteTeams.push(team);
      await this.userRepository.save(user);
    }
  }

  async getFavoriteTeams(userId: number): Promise<Team[]> {
    const user = await this.userRepository.findOne({
      where: { id: userId },
      relations: ["favoriteTeams", "favoriteTeams.group"],
    });

    if (!user) {
      throw new NotFoundError("User not found");
    }

    return user.favoriteTeams;
  }

  async removeFavoriteTeam(userId: number, teamId: number): Promise<void> {
    const user = await this.userRepository.findOne({
      where: { id: userId },
      relations: ["favoriteTeams"],
    });

    if (!user) {
      throw new NotFoundError("User not found");
    }

    const team = await this.teamRepository.findOne({
      where: { id: teamId },
    });

    if (!team) {
      throw new NotFoundError("Team not found");
    }

    user.favoriteTeams = user.favoriteTeams.filter((t) => t.id !== teamId);
    await this.userRepository.save(user);
  }
}
