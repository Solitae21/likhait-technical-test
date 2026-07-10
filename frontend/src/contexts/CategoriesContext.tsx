/**
 * Shared category list, backed by the API.
 *
 * Every consumer (the Add/Edit Expense forms, the Add Category modal) reads
 * from this single provider so that a newly created category shows up
 * everywhere immediately, without prop-drilling or refetching.
 */

import React, {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useState,
} from "react";
import { Category } from "../types";
import { fetchCategories, createCategory } from "../services/api";

interface CategoriesContextValue {
  categories: Category[];
  loading: boolean;
  error: string | null;
  refresh: () => Promise<void>;
  addCategory: (name: string) => Promise<Category>;
}

const CategoriesContext = createContext<CategoriesContextValue | undefined>(
  undefined,
);

function sortByName(categories: Category[]): Category[] {
  return [...categories].sort((a, b) => a.name.localeCompare(b.name));
}

export function CategoriesProvider({
  children,
}: {
  children: React.ReactNode;
}) {
  const [categories, setCategories] = useState<Category[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const refresh = useCallback(async () => {
    try {
      setLoading(true);
      setError(null);
      const data = await fetchCategories();
      setCategories(sortByName(data));
    } catch (err) {
      console.error("Error fetching categories:", err);
      setError("Failed to load categories");
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    refresh();
  }, [refresh]);

  const addCategory = useCallback(async (name: string) => {
    const created = await createCategory(name);
    setCategories((prev) => sortByName([...prev, created]));
    return created;
  }, []);

  const value: CategoriesContextValue = {
    categories,
    loading,
    error,
    refresh,
    addCategory,
  };

  return (
    <CategoriesContext.Provider value={value}>
      {children}
    </CategoriesContext.Provider>
  );
}

export function useCategories(): CategoriesContextValue {
  const context = useContext(CategoriesContext);
  if (!context) {
    throw new Error("useCategories must be used within a CategoriesProvider");
  }
  return context;
}
