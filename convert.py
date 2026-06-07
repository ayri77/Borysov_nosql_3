import csv
import re
from pathlib import Path


RAW_DATA_DIR = Path("ml-1m")
IMPORT_DIR = Path("import")
MOVIE_TITLE_PATTERN = re.compile(r"^(?P<title>.*)\s+\((?P<year>\d{4})\)$")


def convert_dat_to_csv(input_file: Path, output_file: Path, header: list[str], keep_columns: int | None = None) -> None:
    """
    Convert a MovieLens .dat file with '::' separator and latin-1 encoding to UTF-8 CSV.

    Optionally keep only the first N columns when keep_columns is provided.
    """
    with input_file.open("r", encoding="latin-1") as f_in, output_file.open(
        "w", newline="", encoding="utf-8"
    ) as f_out:
        writer = csv.writer(f_out)
        writer.writerow(header)

        for line in f_in:
            parts = line.rstrip("\n").split("::")

            if keep_columns is not None:
                parts = parts[:keep_columns]

            writer.writerow(parts)


def parse_movie_title(raw_title: str) -> tuple[str, str]:
    """
    Extract the movie title and release year from a MovieLens title string.

    Example:
        "Toy Story (1995)" -> ("Toy Story", "1995")

    If the year cannot be parsed, return the original title and an empty year.
    """
    match = MOVIE_TITLE_PATTERN.match(raw_title)

    if match:
        return match.group("title"), match.group("year")

    return raw_title, ""


def convert_movies_dat_to_csv(input_file: Path, output_file: Path, header: list[str]) -> None:
    """
    Convert MovieLens movies.dat to UTF-8 CSV and split the raw title into title and year.

    The original MovieLens movie title contains the release year in parentheses.
    Example:
        "Toy Story (1995)" -> title="Toy Story", year="1995"
    """
    with input_file.open("r", encoding="latin-1") as f_in, output_file.open(
        "w", newline="", encoding="utf-8"
    ) as f_out:
        writer = csv.writer(f_out)
        writer.writerow(header)

        for line in f_in:
            parts = line.rstrip("\n").split("::")

            movie_id = parts[0]
            raw_title = parts[1]
            genres = parts[2]

            title, year = parse_movie_title(raw_title)

            writer.writerow([movie_id, title, year, genres])


def main() -> None:
    IMPORT_DIR.mkdir(exist_ok=True)

    convert_movies_dat_to_csv(
        input_file=RAW_DATA_DIR / "movies.dat",
        output_file=IMPORT_DIR / "movies.csv",
        header=["movieId", "title", "year", "genres"],
    )

    convert_dat_to_csv(
        input_file=RAW_DATA_DIR / "ratings.dat",
        output_file=IMPORT_DIR / "ratings.csv",
        header=["userId", "movieId", "rating", "timestamp"],
    )

    convert_dat_to_csv(
        input_file=RAW_DATA_DIR / "users.dat",
        output_file=IMPORT_DIR / "users.csv",
        header=["userId", "gender", "age", "occupation", "zipCode"],
    )

    print("Conversion completed successfully.")
    print("Generated files:")
    print(f"- {IMPORT_DIR / 'movies.csv'}")
    print(f"- {IMPORT_DIR / 'ratings.csv'}")
    print(f"- {IMPORT_DIR / 'users.csv'}")


if __name__ == "__main__":
    main()